#!/bin/bash

# NFT Marketplace Deployment Script for pcabdas.biz
# Customized for your AWS setup in ap-south-1

set -e

# Your specific configuration
DOMAIN_NAME="pcabdas.biz"
AWS_REGION="ap-south-1"
AWS_ACCOUNT_ID="314146319737"
S3_BUCKET="web3nftmark1"
DYNAMODB_TABLE_ARN="arn:aws:dynamodb:ap-south-1:314146319737:table/web3metadata"
PROJECT_NAME="nft-marketplace"
DEPLOYMENT_TYPE="lightsail"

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

# Check AWS CLI configuration
check_aws_config() {
    log_info "Checking AWS CLI configuration..."
    
    if ! aws sts get-caller-identity >/dev/null 2>&1; then
        log_error "AWS CLI not configured or credentials invalid"
        log_info "Please run: aws configure"
        exit 1
    fi
    
    CURRENT_ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
    if [ "$CURRENT_ACCOUNT" != "$AWS_ACCOUNT_ID" ]; then
        log_warning "AWS Account ID mismatch. Expected: $AWS_ACCOUNT_ID, Current: $CURRENT_ACCOUNT"
    fi
    
    CURRENT_REGION=$(aws configure get region)
    if [ "$CURRENT_REGION" != "$AWS_REGION" ]; then
        log_warning "AWS Region mismatch. Expected: $AWS_REGION, Current: $CURRENT_REGION"
        log_info "Setting region to $AWS_REGION"
        aws configure set region $AWS_REGION
    fi
    
    log_success "AWS CLI configuration verified"
}

# Check if required AWS resources exist
check_aws_resources() {
    log_info "Checking existing AWS resources..."
    
    # Check S3 bucket
    if aws s3 ls "s3://$S3_BUCKET" >/dev/null 2>&1; then
        log_success "S3 bucket '$S3_BUCKET' exists"
    else
        log_error "S3 bucket '$S3_BUCKET' not found"
        log_info "Please create the bucket or update the bucket name"
        exit 1
    fi
    
    # Check DynamoDB table
    if aws dynamodb describe-table --table-name web3metadata >/dev/null 2>&1; then
        log_success "DynamoDB table 'web3metadata' exists"
    else
        log_error "DynamoDB table 'web3metadata' not found"
        log_info "Please create the table or update the table name"
        exit 1
    fi
    
    log_success "AWS resources verified"
}

# Deploy infrastructure
deploy_infrastructure() {
    log_info "Deploying AWS infrastructure..."
    
    cd terraform
    
    # Initialize Terraform
    terraform init
    
    # Plan deployment
    terraform plan -var="domain_name=$DOMAIN_NAME" -var="deployment_type=$DEPLOYMENT_TYPE"
    
    # Apply infrastructure
    log_warning "This will create AWS resources. Continue? (y/N)"
    read -r response
    if [[ "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
        terraform apply -auto-approve -var="domain_name=$DOMAIN_NAME" -var="deployment_type=$DEPLOYMENT_TYPE"
        log_success "Infrastructure deployed successfully"
    else
        log_error "Infrastructure deployment cancelled"
        exit 1
    fi
    
    cd ..
}

# Build and push Docker images
build_and_push_images() {
    log_info "Building and pushing Docker images..."
    
    # Set environment variables for build
    export DOMAIN_NAME=$DOMAIN_NAME
    export AWS_REGION=$AWS_REGION
    export AWS_ACCOUNT_ID=$AWS_ACCOUNT_ID
    
    # Build and push
    ./scripts/build-and-push.sh
    
    # Load image URIs
    if [ -f .env.images ]; then
        source .env.images
        export FRONTEND_IMAGE
        export BACKEND_IMAGE
        log_success "Docker images built and pushed successfully"
    else
        log_error "Failed to build and push Docker images"
        exit 1
    fi
}

# Deploy to Lightsail
deploy_lightsail() {
    log_info "Deploying to AWS Lightsail..."
    
    # Set environment variables
    export DOMAIN_NAME=$DOMAIN_NAME
    export FRONTEND_IMAGE=$FRONTEND_IMAGE
    export BACKEND_IMAGE=$BACKEND_IMAGE
    export AWS_REGION=$AWS_REGION
    
    # Deploy to Lightsail
    ./scripts/deploy-lightsail.sh
    
    log_success "Lightsail deployment completed"
}

# Update Route 53 DNS (if needed)
update_dns() {
    log_info "Checking DNS configuration..."
    
    # Get Lightsail static IP
    LIGHTSAIL_IP=$(terraform -chdir=terraform output -raw lightsail_static_ip 2>/dev/null || echo "")
    
    if [ ! -z "$LIGHTSAIL_IP" ]; then
        log_info "Lightsail IP: $LIGHTSAIL_IP"
        log_info "DNS should be automatically configured by Terraform"
    else
        log_warning "Could not retrieve Lightsail IP"
    fi
}

# Verify deployment
verify_deployment() {
    log_info "Verifying deployment..."
    
    # Wait for DNS propagation
    log_info "Waiting for DNS propagation (this may take a few minutes)..."
    sleep 60
    
    # Test endpoints
    log_info "Testing endpoints..."
    
    # Test HTTPS
    if curl -s -o /dev/null -w "%{http_code}" "https://$DOMAIN_NAME" | grep -q "200"; then
        log_success "Frontend is responding at https://$DOMAIN_NAME"
    else
        log_warning "Frontend not yet responding, DNS may still be propagating"
    fi
    
    # Test API
    if curl -s -o /dev/null -w "%{http_code}" "https://$DOMAIN_NAME/api/health" | grep -q "200"; then
        log_success "API is responding at https://$DOMAIN_NAME/api/health"
    else
        log_warning "API not yet responding"
    fi
}

# Display deployment summary
display_summary() {
    log_success "Deployment completed successfully!"
    echo ""
    echo "=================================="
    echo "DEPLOYMENT SUMMARY FOR PCABDAS.BIZ"
    echo "=================================="
    echo "Domain: https://$DOMAIN_NAME"
    echo "AWS Region: $AWS_REGION"
    echo "AWS Account: $AWS_ACCOUNT_ID"
    echo "S3 Bucket: $S3_BUCKET"
    echo "DynamoDB Table: web3metadata"
    echo ""
    
    # Get Lightsail IP
    LIGHTSAIL_IP=$(terraform -chdir=terraform output -raw lightsail_static_ip 2>/dev/null || echo "Not available")
    echo "Lightsail IP: $LIGHTSAIL_IP"
    echo ""
    
    echo "Next Steps:"
    echo "1. Update your smart contract addresses in frontend/.env.production"
    echo "2. Configure your IPFS metadata URLs"
    echo "3. Test all marketplace functionality"
    echo "4. Monitor your application logs"
    echo ""
    echo "Useful Commands:"
    echo "- View logs: ssh -i ~/.ssh/lightsail-key.pem ubuntu@$LIGHTSAIL_IP 'docker-compose logs -f'"
    echo "- Update deployment: ./deploy-pcabdas.sh --update"
    echo "- Destroy infrastructure: terraform -chdir=terraform destroy"
    echo ""
    echo "Your NFT Marketplace is now live at: https://$DOMAIN_NAME"
}

# Update deployment (skip infrastructure)
update_deployment() {
    log_info "Updating application deployment..."
    
    build_and_push_images
    deploy_lightsail
    verify_deployment
    
    log_success "Application updated successfully!"
}

# Main execution
main() {
    log_info "Starting NFT Marketplace deployment for pcabdas.biz..."
    
    check_aws_config
    check_aws_resources
    
    if [ "$1" = "--update" ]; then
        update_deployment
    else
        deploy_infrastructure
        build_and_push_images
        deploy_lightsail
        update_dns
        verify_deployment
    fi
    
    display_summary
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --update)
            UPDATE_ONLY=true
            shift
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo "Options:"
            echo "  --update    Update application only (skip infrastructure)"
            echo "  --help      Show this help message"
            echo ""
            echo "This script deploys the NFT Marketplace to:"
            echo "- Domain: $DOMAIN_NAME"
            echo "- AWS Region: $AWS_REGION"
            echo "- AWS Account: $AWS_ACCOUNT_ID"
            echo "- S3 Bucket: $S3_BUCKET"
            echo "- DynamoDB Table: web3metadata"
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Execute main function
main "$@"
