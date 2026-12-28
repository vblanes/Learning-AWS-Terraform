#!/usr/bin/env bash
set -euo pipefail

TASK_ARN=$(
  aws ecs list-tasks \
    --cluster aws-learning-cluster \
    --service-name student-stress-api \
    --region eu-north-1 \
    --query "taskArns[0]" \
    --output text
)

ENI_ID=$(
  aws ecs describe-tasks \
    --cluster aws-learning-cluster \
    --tasks "$TASK_ARN" \
    --region eu-north-1 \
    --query "tasks[0].attachments[0].details[?name=='networkInterfaceId'].value" \
    --output text
)

PUBLIC_IP=$(
  aws ec2 describe-network-interfaces \
    --network-interface-ids "$ENI_ID" \
    --region eu-north-1 \
    --query "NetworkInterfaces[0].Association.PublicIp" \
    --output text
)

echo "Task IP: $PUBLIC_IP"
"$(dirname "$0")/test_predict.sh" "http://${PUBLIC_IP}:8000"
