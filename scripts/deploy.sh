#!/bin/bash

# NFT Marketplace Complete Deployment Script
# This script orchestrates the entire deployment process

set -e

# Configuration
PROJECT_NAME="${PROJECT_NAME:-nft-marketplace}"
AWS_REGION="${AWS_REGION:-us-east-1}"
DEPLOYMENT_TYPE="${DEPLOYMENT_TYPE:-lightsail}"
DOMAIN_NAME="${DOMAIN_NAME}"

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
    
    if ! command -v terraform &> /dev/null; then
        log_error "Terraform is not installed"
        exit 1
    fi
    
    if [ -z "$DOMAIN_NAME" ]; then
        log_error "DOMAIN_NAME environment variable is required"
        exit 1
    fi
    
    log_success "Prerequisites check completed"
}

# Setup Terraform
setup_terraform() {
    log_info "Setting up Terraform..."
    
    cd terraform
    
    # Initialize Terraform
    terraform init
    
    # Plan Terraform
    terraform plan -var="domain_name=$DOMAIN_NAME" -var="deployment_type=$DEPLOYMENT_TYPE"
    
    # Apply Terraform
    log_warning "This will create AWS resources. Continue? (y/N)"
    read -r response
    if [[ "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
        terraform apply -auto-approve -var="domain_name=$DOMAIN_NAME" -var="deployment_type=$DEPLOYMENT_TYPE"
        log_success "Terraform infrastructure created"
    else
        log_error "Deployment cancelled by user"
        exit 1
    fi
    
    cd ..
}

# Build and push Docker images
build_and_push_images() {
    log_info "Building and pushing Docker images..."
    
    # Load image URIs from Terraform output
    source <(terraform -chdir=terraform output -json | jq -r 'to_entries[] | "export \(.key | ascii_upcase)=\(.value.value)"')
    
    # Run build and push script
    ./scripts/build-and-push.sh
    
    # Load image URIs
    if [ -f .env.images ]; then
        source .env.images
        export FRONTEND_IMAGE
        export BACKEND_IMAGE
        log_success "Docker images built and pushed"
    else
        log_error "Failed to build and push Docker images"
        exit 1
    fi
}

# Deploy to Lightsail
deploy_lightsail() {
    log_info "Deploying to Lightsail..."
    
    # Load Lightsail static IP
    LIGHTSAIL_IP=$(terraform -chdir=terraform output -raw lightsail_static_ip)
    
    # Deploy to Lightsail
    ./scripts/deploy-lightsail.sh
    
    log_success "Lightsail deployment completed"
}

# Deploy to ECS Fargate
deploy_ecs() {
    log_info "Deploying to ECS Fargate..."
    
    ./scripts/deploy-ecs.sh
    
    log_success "ECS Fargate deployment completed"
}

# Update Route 53 (if using Lightsail)
update_route53_lightsail() {
    if [ "$DEPLOYMENT_TYPE" = "lightsail" ]; then
        log_info "Route 53 record already configured by Terraform"
    fi
}

# Verify deployment
verify_deployment() {
    log_info "Verifying deployment..."
    
    # Wait for DNS propagation
    log_info "Waiting for DNS propagation (this may take a few minutes)..."
    sleep 60
    
    # Test HTTPS endpoint
    if curl -s -o /dev/null -w "%{http_code}" "https://$DOMAIN_NAME" | grep -q "200"; then
        log_success "HTTPS endpoint is responding"
    else
        log_warning "HTTPS endpoint not yet responding, DNS may still be propagating"
    fi
    
    # Test API endpoint
    if curl -s -o /dev/null -w "%{http_code}" "https://$DOMAIN_NAME/api/health" | grep -q "200"; then
        log_success "API endpoint is responding"
    else
        log_warning "API endpoint not yet responding"
    fi
}

# Display deployment summary
display_summary() {
    log_success "Deployment completed successfully!"
    echo ""
    echo "=================================="
    echo "DEPLOYMENT SUMMARY"
    echo "=================================="
    echo "Domain: https://$DOMAIN_NAME"
    echo "Deployment Type: $DEPLOYMENT_TYPE"
    echo "AWS Region: $AWS_REGION"
    echo ""
    
    if [ "$DEPLOYMENT_TYPE" = "lightsail" ]; then
        LIGHTSAIL_IP=$(terraform -chdir=terraform output -raw lightsail_static_ip)
        echo "Lightsail IP: $LIGHTSAIL_IP"
    else
        ALB_DNS=$(terraform -chdir=terraform output -raw alb_dns_name)
        echo "ALB DNS: $ALB_DNS"
    fi
    
    echo ""
    echo "Next Steps:"
    echo "1. Update your smart contract addresses in the frontend environment"
    echo "2. Configure your IPFS metadata URLs"
    echo "3. Test all marketplace functionality"
    echo "4. Monitor your application logs"
    echo ""
    echo "Useful Commands:"
    echo "- View logs: aws logs tail /ecs/$PROJECT_NAME-frontend --follow"
    echo "- Update deployment: ./scripts/deploy.sh"
    echo "- Destroy infrastructure: terraform -chdir=terraform destroy"
}

# Main execution
main() {
    log_info "Starting NFT Marketplace deployment..."
    
    check_prerequisites
    setup_terraform
    build_and_push_images
    
    if [ "$DEPLOYMENT_TYPE" = "lightsail" ]; then
        deploy_lightsail
    else
        deploy_ecs
    fi
    
    update_route53_lightsail
    verify_deployment
    display_summary
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --deployment-type)
            DEPLOYMENT_TYPE="$2"
            if [[ ! "$DEPLOYMENT_TYPE" =~ ^(lightsail|ecs)$ ]]; then
                log_error "Deployment type must be 'lightsail' or 'ecs'"
                exit 1
            fi
            shift 2
            ;;
        --region)
            AWS_REGION="$2"
            shift 2
            ;;
        --domain)
            DOMAIN_NAME="$2"
            shift 2
            ;;
        --skip-terraform)
            SKIP_TERRAFORM=true
            shift
            ;;
        --skip-build)
            SKIP_BUILD=true
            shift
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo "Options:"
            echo "  --deployment-type TYPE   Deployment type: lightsail or ecs (default: lightsail)"
            echo "  --region REGION          AWS region (default: us-east-1)"
            echo "  --domain DOMAIN          Domain name for the application"
            echo "  --skip-terraform         Skip Terraform infrastructure setup"
            echo "  --skip-build             Skip Docker build and push"
            echo "  --help                   Show this help message"
            echo ""
            echo "Required environment variables:"
            echo "  DOMAIN_NAME             Your domain name"
            echo ""
            echo "Optional environment variables:"
            echo "  CONTRACT_ADDRESS        Smart contract address"
            echo "  NFT_TOKEN_ADDRESS       NFT token contract address"
            echo "  CHAIN_ID               Blockchain chain ID"
            echo "  RPC_URL                Blockchain RPC URL"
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
