#!/bin/bash

# NFT Marketplace ECS Fargate Deployment Script
# This script deploys the application to AWS ECS Fargate

set -e

# Configuration
PROJECT_NAME="${PROJECT_NAME:-nft-marketplace}"
AWS_REGION="${AWS_REGION:-us-east-1}"
CLUSTER_NAME="${CLUSTER_NAME:-nft-marketplace-cluster}"
DOMAIN_NAME="${DOMAIN_NAME}"
FRONTEND_IMAGE="${FRONTEND_IMAGE}"
BACKEND_IMAGE="${BACKEND_IMAGE}"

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

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    if ! command -v aws &> /dev/null; then
        log_error "AWS CLI is not installed"
        exit 1
    fi
    
    if ! command -v jq &> /dev/null; then
        log_error "jq is not installed"
        exit 1
    fi
    
    if [ -z "$DOMAIN_NAME" ]; then
        log_error "DOMAIN_NAME environment variable is required"
        exit 1
    fi
    
    if [ -z "$FRONTEND_IMAGE" ]; then
        log_error "FRONTEND_IMAGE environment variable is required"
        exit 1
    fi
    
    if [ -z "$BACKEND_IMAGE" ]; then
        log_error "BACKEND_IMAGE environment variable is required"
        exit 1
    fi
    
    log_success "Prerequisites check completed"
}

# Get AWS Account ID
get_aws_account_id() {
    AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    log_success "AWS Account ID: $AWS_ACCOUNT_ID"
}

# Create ECS Task Execution Role
create_task_execution_role() {
    log_info "Creating ECS Task Execution Role..."
    
    # Check if role already exists
    if aws iam get-role --role-name "${PROJECT_NAME}-ecs-task-execution-role" >/dev/null 2>&1; then
        log_info "ECS Task Execution Role already exists"
        return
    fi
    
    # Create trust policy
    cat > /tmp/ecs-trust-policy.json << EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "ecs-tasks.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

    # Create role
    aws iam create-role \
        --role-name "${PROJECT_NAME}-ecs-task-execution-role" \
        --assume-role-policy-document file:///tmp/ecs-trust-policy.json

    # Attach policy
    aws iam attach-role-policy \
        --role-name "${PROJECT_NAME}-ecs-task-execution-role" \
        --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy

    log_success "ECS Task Execution Role created"
    rm /tmp/ecs-trust-policy.json
}

# Create ECS Task Definition
create_task_definition() {
    log_info "Creating ECS Task Definition..."
    
    cat > /tmp/task-definition.json << EOF
{
  "family": "${PROJECT_NAME}-task",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "1024",
  "memory": "2048",
  "executionRoleArn": "arn:aws:iam::${AWS_ACCOUNT_ID}:role/${PROJECT_NAME}-ecs-task-execution-role",
  "containerDefinitions": [
    {
      "name": "frontend",
      "image": "${FRONTEND_IMAGE}",
      "portMappings": [
        {
          "containerPort": 3000,
          "protocol": "tcp"
        }
      ],
      "essential": true,
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/${PROJECT_NAME}-frontend",
          "awslogs-region": "${AWS_REGION}",
          "awslogs-stream-prefix": "ecs"
        }
      }
    },
    {
      "name": "backend",
      "image": "${BACKEND_IMAGE}",
      "portMappings": [
        {
          "containerPort": 8080,
          "protocol": "tcp"
        }
      ],
      "essential": true,
      "environment": [
        {
          "name": "PORT",
          "value": "8080"
        },
        {
          "name": "ENV",
          "value": "production"
        },
        {
          "name": "CORS_ORIGIN",
          "value": "https://${DOMAIN_NAME}"
        }
      ],
      "healthCheck": {
        "command": ["CMD-SHELL", "curl -f http://localhost:8080/health || exit 1"],
        "interval": 30,
        "timeout": 5,
        "retries": 3
      },
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/${PROJECT_NAME}-backend",
          "awslogs-region": "${AWS_REGION}",
          "awslogs-stream-prefix": "ecs"
        }
      }
    }
  ]
}
EOF

    # Register task definition
    aws ecs register-task-definition --cli-input-json file:///tmp/task-definition.json
    
    log_success "ECS Task Definition created"
    rm /tmp/task-definition.json
}

# Create CloudWatch Log Groups
create_log_groups() {
    log_info "Creating CloudWatch Log Groups..."
    
    aws logs create-log-group --log-group-name "/ecs/${PROJECT_NAME}-frontend" 2>/dev/null || log_info "Frontend log group already exists"
    aws logs create-log-group --log-group-name "/ecs/${PROJECT_NAME}-backend" 2>/dev/null || log_info "Backend log group already exists"
    
    log_success "CloudWatch Log Groups created"
}

# Get VPC and Subnet Information
get_network_info() {
    log_info "Getting VPC and subnet information..."
    
    VPC_ID=$(aws ec2 describe-vpcs --filters "Name=tag:Name,Values=${PROJECT_NAME}-vpc" --query 'Vpcs[0].VpcId' --output text)
    SUBNET_IDS=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=${VPC_ID}" "Name=tag:Name,Values=${PROJECT_NAME}-public-subnet-*" --query 'Subnets[].SubnetId' --output text | tr '\t' ',')
    SECURITY_GROUP_ID=$(aws ec2 describe-security-groups --filters "Name=group-name,Values=${PROJECT_NAME}-ecs-sg" --query 'SecurityGroups[0].GroupId' --output text)
    
    log_success "VPC ID: $VPC_ID"
    log_success "Subnet IDs: $SUBNET_IDS"
    log_success "Security Group ID: $SECURITY_GROUP_ID"
}

# Create ECS Service
create_ecs_service() {
    log_info "Creating ECS Service..."
    
    # Check if service already exists
    if aws ecs describe-services --cluster $CLUSTER_NAME --services "${PROJECT_NAME}-service" --query 'services[0].serviceName' --output text 2>/dev/null | grep -q "${PROJECT_NAME}-service"; then
        log_info "ECS Service already exists, updating..."
        aws ecs update-service \
            --cluster $CLUSTER_NAME \
            --service "${PROJECT_NAME}-service" \
            --task-definition "${PROJECT_NAME}-task"
    else
        log_info "Creating new ECS Service..."
        aws ecs create-service \
            --cluster $CLUSTER_NAME \
            --service-name "${PROJECT_NAME}-service" \
            --task-definition "${PROJECT_NAME}-task" \
            --desired-count 1 \
            --launch-type FARGATE \
            --network-configuration "awsvpcConfiguration={subnets=[${SUBNET_IDS}],securityGroups=[${SECURITY_GROUP_ID}],assignPublicIp=ENABLED}" \
            --load-balancers "targetGroupArn=$(get_target_group_arn frontend),containerName=frontend,containerPort=3000" \
            --health-check-grace-period-seconds 60
    fi
    
    log_success "ECS Service created/updated"
}

# Get ALB Target Group ARN
get_target_group_arn() {
    local service_name=$1
    aws elbv2 describe-target-groups --names "${PROJECT_NAME}-${service_name}-tg" --query 'TargetGroups[0].TargetGroupArn' --output text
}

# Wait for service to be stable
wait_for_service_stable() {
    log_info "Waiting for ECS Service to be stable..."
    
    aws ecs wait services-stable \
        --cluster $CLUSTER_NAME \
        --services "${PROJECT_NAME}-service"
    
    log_success "ECS Service is stable"
}

# Update ALB Target Group for Backend
update_backend_target_group() {
    log_info "Updating backend target group..."
    
    # Get task ARN
    TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name "${PROJECT_NAME}-service" --query 'taskArns[0]' --output text)
    
    if [ "$TASK_ARN" != "None" ] && [ "$TASK_ARN" != "" ]; then
        # Get task IP
        TASK_IP=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --query 'tasks[0].attachments[0].details[?name==`privateIPv4Address`].value' --output text)
        
        # Get backend target group ARN
        BACKEND_TG_ARN=$(get_target_group_arn backend)
        
        # Register backend target
        aws elbv2 register-targets \
            --target-group-arn $BACKEND_TG_ARN \
            --targets Id=$TASK_IP,Port=8080
        
        log_success "Backend target registered"
    else
        log_warning "No running tasks found for backend target registration"
    fi
}

# Get ALB DNS Name
get_alb_dns() {
    ALB_DNS=$(aws elbv2 describe-load-balancers --names "${PROJECT_NAME}-alb" --query 'LoadBalancers[0].DNSName' --output text)
    log_info "ALB DNS Name: $ALB_DNS"
}

# Main execution
main() {
    log_info "Starting ECS Fargate deployment..."
    
    check_prerequisites
    get_aws_account_id
    create_task_execution_role
    create_log_groups
    create_task_definition
    get_network_info
    create_ecs_service
    wait_for_service_stable
    update_backend_target_group
    get_alb_dns
    
    log_success "ECS Fargate deployment completed successfully!"
    log_info "Your application is available at: https://$DOMAIN_NAME"
    log_info "ALB DNS: $ALB_DNS"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --cluster-name)
            CLUSTER_NAME="$2"
            shift 2
            ;;
        --region)
            AWS_REGION="$2"
            shift 2
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo "Options:"
            echo "  --cluster-name NAME ECS cluster name (default: nft-marketplace-cluster)"
            echo "  --region REGION     AWS region (default: us-east-1)"
            echo "  --help            Show this help message"
            echo ""
            echo "Required environment variables:"
            echo "  DOMAIN_NAME        Your domain name"
            echo "  FRONTEND_IMAGE     Frontend Docker image URI"
            echo "  BACKEND_IMAGE      Backend Docker image URI"
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Execute main function
main
