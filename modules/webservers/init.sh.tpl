#!/bin/bash
set -e  # Exit on any error

# -------------------------
# SYSTEM SETUP
# -------------------------

# Update system and install required packages
sudo apt update && sudo apt install -y ca-certificates curl gnupg && sudo install -m 0755 -d /etc/apt/keyrings && curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg && sudo chmod a+r /etc/apt/keyrings/docker.gpg && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
apt update -y
apt full-upgrade -y
apt install -y docker.io docker-compose-plugin git webhook 

# -------------------------
# WAIT FOR EBS VOLUME
# -------------------------

# Wait until EBS volume is ready
while [ ! -e /dev/nvme1n1 ]; do
  sleep 10
done

# Format the volume if not already formatted
if ! blkid /dev/nvme1n1; then
  mkfs.ext4 /dev/nvme1n1
fi

# Mount the volume
mkdir -p /mnt/data
mount /dev/nvme1n1 /mnt/data
echo "/dev/nvme1n1 /mnt/data ext4 defaults,nofail 0 2" >> /etc/fstab

# -------------------------
# ALLOW SSH FROM TWO USERS
# -------------------------

mkdir -p /home/ubuntu/.ssh
cat <<EOF >/home/ubuntu/.ssh/authorized_keys
${ssh_user1_pubkey}
${ssh_user2_pubkey}
EOF

chmod 600 /home/ubuntu/.ssh/authorized_keys
chown -R ubuntu:ubuntu /home/ubuntu/.ssh

# -------------------------
# SSH GITHUB DEPLOY KEY SETUP
# -------------------------

usermod -aG docker ubuntu  # Add ubuntu user to docker group
mkdir -p /home/ubuntu/.ssh

# Inject the deploy key securely
cat <<EOKEY >/home/ubuntu/.ssh/github_key
${github_deploy_key}
EOKEY

chmod 600 /home/ubuntu/.ssh/github_key
chown ubuntu:ubuntu /home/ubuntu/.ssh/github_key

# Add GitHub to known hosts
ssh-keyscan github.com >> /home/ubuntu/.ssh/known_hosts
chown ubuntu:ubuntu /home/ubuntu/.ssh/known_hosts

# Create SSH config for using deploy key
cat <<EOFCONFIG >/home/ubuntu/.ssh/config
Host github.com
  IdentityFile ~/.ssh/github_key
  User git
  StrictHostKeyChecking no
EOFCONFIG

chmod 600 /home/ubuntu/.ssh/config
chown ubuntu:ubuntu /home/ubuntu/.ssh/config
sudo chown -R ubuntu:ubuntu /mnt/data


# -------------------------
# GIT CLONE PRIVATE REPO
# -------------------------

# Format: git@github.com:<username>/<repo>.git
sudo -u ubuntu git clone git@github.com:EnvisionSAI/AMACC-Chatbot.git /mnt/data/AMACC-Chatbot || true

# -------------------------
# CREATE WEBHOOK SCRIPT
# -------------------------

mkdir -p /home/ubuntu/webhooks

# The script to run on webhook trigger (Git pull and Docker restart)
cat <<EOFWEBHOOK >/home/ubuntu/webhooks/hook.sh
#!/bin/bash
echo "Webhook triggered at $(date)" >> /home/ubuntu/webhooks/hook.log
cd /mnt/data/AMACC-Chatbot || exit 1
/usr/bin/git stash >> /tmp/webhook.log 2>&1
/usr/bin/git pull >> /tmp/webhook.log 2>&1
/usr/bin/docker compose -f dockerfiles/docker-compose.yaml down >> /tmp/webhook.log 2>&1
/usr/bin/docker compose -f dockerfiles/docker-compose.yaml up -d --build >> /tmp/webhook.log 2>&1
EOFWEBHOOK
 
chmod +x /home/ubuntu/webhooks/hook.sh
chown -R ubuntu:ubuntu /home/ubuntu/webhooks

# -------------------------
# WEBHOOK CONFIGURATION (GitHub webhook will use this)
# -------------------------

cat <<EOFWEBJSON >/home/ubuntu/webhooks/hook.json
[
  {
    "id": "auto-redeploy",
    "execute-command": "/home/ubuntu/webhooks/hook.sh",
    "command-working-directory": "/mnt/data/AMACC-Chatbot",
    "trigger-rule": {
      "match": {
        "type": "payload-hash-sha256",
        "secret": "${github_secret_webhook}",
        "parameter": {
          "source": "header",
          "name": "X-Hub-Signature-256"
        }
      }
    }
  }
]
EOFWEBJSON

chown -R ubuntu:ubuntu /home/ubuntu/webhooks

# -------------------------
# SYSTEMD SERVICE FOR WEBHOOK
# -------------------------

cat <<EOFWEBHOOKSERVICE >/etc/systemd/system/webhook.service
[Unit]
Description=Webhook Service
After=network.target

[Service]
ExecStart=/usr/bin/webhook -hooks /home/ubuntu/webhooks/hook.json -verbose -ip 0.0.0.0 -port 9000
Restart=always
User=ubuntu

[Install]
WantedBy=multi-user.target
EOFWEBHOOKSERVICE

# -------------------------
# SSL FOLDER SETUP (if NGINX uses SSL in your repo)
# -------------------------

#mkdir -p /mnt/data/AMACC-Chatbot/nginx/ssl-custom
#chown -R ubuntu:ubuntu /mnt/data/AMACC-Chatbot/nginx/ssl-custom

# -------------------------
# FINALIZE AND RUN SERVICES
# -------------------------
sudo systemctl stop docker
sudo mv /var/lib/docker /mnt/data/docker
sudo ln -s /mnt/data/docker /var/lib/docker
sudo systemctl start docker
systemctl daemon-reexec
systemctl daemon-reload
systemctl enable webhook
systemctl start webhook

# Initial container launch
cd /mnt/data/AMACC-Chatbot
chmod -R 755 ./certbot
docker compose -f dockerfiles/docker-compose.yaml up -d --build