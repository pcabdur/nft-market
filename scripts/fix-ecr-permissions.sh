#!/bin/bash

# Script to fix ECR permissions for Lightsail instance
# This script attaches the necessary ECR policy to the Lightsail instance role

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Configuration
AWS_REGION="${AWS_REGION:-us-east-1}"
ROLE_NAME="AmazonLightsailInstanceRole"

log_info "Fixing ECR permissions for Lightsail instance role..."

# Create ECR policy document
cat > ecr-policy.json << 'EOF'
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "ecr:GetAuthorizationToken",
                "ecr:BatchCheckLayerAvailability",
                "ecr:GetDownloadUrlForLayer",
                "ecr:BatchGetImage"
            ],
            "Resource": "*"
        }
    ]
}
EOF

log_info "Created ECR policy document"

# Attach the policy to the Lightsail instance role
log_info "Attaching ECR policy to $ROLE_NAME..."

if aws iam put-role-policy --role-name $ROLE_NAME --policy-name LightsailECRAccess --policy-document file://ecr-policy.json; then
    log_success "ECR policy attached successfully to $ROLE_NAME"
else
    log_error "Failed to attach ECR policy. You may need to run this with appropriate AWS credentials."
    log_info "Make sure you have the following permissions:"
    log_info "- iam:PutRolePolicy"
    log_info "- iam:GetRole"
    exit 1
fi

# Clean up
rm ecr-policy.json

log_success "ECR permissions have been fixed!"
log_info "You can now run your deployment script again."
