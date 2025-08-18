data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical (Ubuntu)

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_security_group" "rag_sg" {
  name        = "${var.env_prefix}-sg"
  description = "Allow SSH, HTTP, HTTPS, Webhook"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 9000
    to_port     = 9000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
#any traffic will be allowed to leave the instance
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.env_prefix}-sg"
  }
}

resource "aws_key_pair" "rag_key" {
  key_name   = "${var.env_prefix}-key"
  public_key = file(var.key_path) 
}

# EC2 Instance
resource "aws_instance" "rag" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.xlarge"
  subnet_id                   = var.subnet_id
  key_name                    = aws_key_pair.rag_key.key_name
  vpc_security_group_ids      = [aws_security_group.rag_sg.id]
  availability_zone           = var.availability_zone
  associate_public_ip_address = true
  user_data = base64encode(templatefile("${path.module}/init.sh.tpl", {
    github_deploy_key = var.github_deploy_key,
    github_secret_webhook = var.github_secret_webhook,
    ssh_user1_pubkey = var.ssh_user1_pubkey,
    ssh_user2_pubkey = var.ssh_user2_pubkey
  }))
  
  user_data_replace_on_change = true
  # provisioner "remote-exec" {
  #   inline = [
  #     "cd /mnt/data/AMACC-Chatbot",
  #     "git pull origin main",
  #     "docker compose down || true",
  #     "docker compose up -d --build"
  #   ]
  #   connection {
  #     type        = "ssh"
  #     user        = "ubuntu"
  #     private_key = file("~/.ssh/id_ed20020709")  # Adjust path to your actual key
  #     host        = aws_instance.rag.public_ip
  #   }
  # }
  
  

  tags = {
    Name = "${var.env_prefix}-ec2"
  }
}
resource "aws_ebs_volume" "rag_volume" {
  availability_zone = var.availability_zone
  size              = 100
  type              = "gp3"
  tags = {
    Name = "rag-ebs-volume"
  }
  
  
}

resource "aws_volume_attachment" "rag_data_volume_attachment" {
  device_name = "/dev/sdf"  
  volume_id   = aws_ebs_volume.rag_volume.id
  instance_id = aws_instance.rag.id
  
}


resource "aws_eip" "rag_eip" {
  instance = aws_instance.rag.id

  tags = {
    Name = "rag-eip"
  }
}

