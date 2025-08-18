#!/bin/sh

# ==== CONFIGURATION ====
INSTANCE_ID="i-0ea37fd4a357128bd"      # Replace with your instance ID
NEW_TYPE="t3.xlarge"                   # Desired instance type (16 GiB RAM)
DEVICE_NAME="/dev/xvda"               # Root device (usually /dev/xvda for Amazon Linux)
REGION="eu-central-1"                     # Your region

# ==== STOP INSTANCE ====
echo "🛑 Stopping instance $INSTANCE_ID..."
#aws ec2 stop-instances --instance-ids "$INSTANCE_ID" --region "$REGION"

echo "⏳ Waiting for the instance to stop..."
aws ec2 wait instance-stopped --instance-ids "$INSTANCE_ID" --region "$REGION"

# ==== MODIFY INSTANCE TYPE ====
echo "🔄 Changing instance type to $NEW_TYPE..."
aws ec2 modify-instance-attribute \
  --instance-id "$INSTANCE_ID" \
  --instance-type "{\"Value\": \"$NEW_TYPE\"}" \
  --region "$REGION"

# ==== GET VOLUME ID ATTACHED TO INSTANCE ====
echo "📦 Getting volume ID..."
VOLUME_ID=$(aws ec2 describe-instances \
  --instance-id "$INSTANCE_ID" \
  --region "$REGION" \
  --query "Reservations[0].Instances[0].BlockDeviceMappings[?DeviceName=='$DEVICE_NAME'].Ebs.VolumeId" \
  --output text)

echo "✅ Volume ID: $VOLUME_ID"

# ==== OPTIONAL: RE-ATTACH VOLUME (only if detached) ====
# This is usually not needed if the instance still has the volume attached
# You can skip this if not needed, or uncomment below to force re-attachment

# echo "📎 Re-attaching volume $VOLUME_ID to $INSTANCE_ID at $DEVICE_NAME..."
# aws ec2 attach-volume \
#   --volume-id "$VOLUME_ID" \
#   --instance-id "$INSTANCE_ID" \
#   --device "$DEVICE_NAME" \
#   --region "$REGION"

# ==== START INSTANCE ====
echo "🚀 Starting instance $INSTANCE_ID..."
aws ec2 start-instances --instance-ids "$INSTANCE_ID" --region "$REGION"

echo "✅ Done! Instance $INSTANCE_ID is now of type $NEW_TYPE and started."
