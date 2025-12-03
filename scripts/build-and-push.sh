#!/bin/bash

# NFT Marketplace AWS Deployment Script
# This script builds and pushes Docker images to AWS ECR

set -e

# Configuration
AWS_REGION="${AWS_REGION:-us-east-1}"
PROJECT_NAME="${PROJECT_NAME:-nft-marketplace}"
FRONTEND_IMAGE_TAG="${FRONTEND_IMAGE_TAG:-latest}"
BACKEND_IMAGE_TAG="${BACKEND_IMAGE_TAG:-latest}"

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

# Check if required tools are installed
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    if ! command -v aws &> /dev/null; then
        log_error "AWS CLI is not installed. Please install it first."
        exit 1
    fi
    
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed. Please install it first."
        exit 1
    fi
    
    if ! command -v jq &> /dev/null; then
        log_warning "jq is not installed. Some features may not work properly."
    fi
    
    log_success "Prerequisites check completed"
}

# Login to AWS ECR
ecr_login() {
    log_info "Logging in to AWS ECR..."
    
    aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com
    
    if [ $? -eq 0 ]; then
        log_success "Successfully logged in to ECR"
    else
        log_error "Failed to login to ECR"
        exit 1
    fi
}

# Get AWS Account ID
get_aws_account_id() {
    log_info "Getting AWS Account ID..."
    AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    
    if [ $? -eq 0 ]; then
        log_success "AWS Account ID: $AWS_ACCOUNT_ID"
    else
        log_error "Failed to get AWS Account ID"
        exit 1
    fi
}

# Build and push frontend image
build_and_push_frontend() {
    log_info "Building and pushing frontend image..."
    
    # Set environment variables for production build
    export VITE_API_URL="https://${DOMAIN_NAME}/api"
    export VITE_CONTRACT_ADDRESS="${CONTRACT_ADDRESS}"
    export VITE_NFT_TOKEN_ADDRESS="${NFT_TOKEN_ADDRESS}"
    export VITE_CHAIN_ID="${CHAIN_ID}"
    export VITE_RPC_URL="${RPC_URL}"
    
    # Build image
    docker build -t $PROJECT_NAME-frontend:$FRONTEND_IMAGE_TAG ./frontend
    
    # Tag for ECR
    docker tag $PROJECT_NAME-frontend:$FRONTEND_IMAGE_TAG $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$PROJECT_NAME-frontend:$FRONTEND_IMAGE_TAG
    
    # Push to ECR
    docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$PROJECT_NAME-frontend:$FRONTEND_IMAGE_TAG
    
    if [ $? -eq 0 ]; then
        log_success "Frontend image pushed successfully"
        echo "$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$PROJECT_NAME-frontend:$FRONTEND_IMAGE_TAG"
    else
        log_error "Failed to push frontend image"
        exit 1
    fi
}

# Build and push backend image
build_and_push_backend() {
    log_info "Building and pushing backend image..."
    
    # Build image
    docker build -t $PROJECT_NAME-backend:$BACKEND_IMAGE_TAG ./backend
    
    # Tag for ECR
    docker tag $PROJECT_NAME-backend:$BACKEND_IMAGE_TAG $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$PROJECT_NAME-backend:$BACKEND_IMAGE_TAG
    
    # Push to ECR
    docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$PROJECT_NAME-backend:$BACKEND_IMAGE_TAG
    
    if [ $? -eq 0 ]; then
        log_success "Backend image pushed successfully"
        echo "$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$PROJECT_NAME-backend:$BACKEND_IMAGE_TAG"
    else
        log_error "Failed to push backend image"
        exit 1
    fi
}

# Clean up local images
cleanup_local_images() {
    log_info "Cleaning up local Docker images..."
    
    docker rmi $PROJECT_NAME-frontend:$FRONTEND_IMAGE_TAG 2>/dev/null || true
    docker rmi $PROJECT_NAME-backend:$BACKEND_IMAGE_TAG 2>/dev/null || true
    docker rmi $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$PROJECT_NAME-frontend:$FRONTEND_IMAGE_TAG 2>/dev/null || true
    docker rmi $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$PROJECT_NAME-backend:$BACKEND_IMAGE_TAG 2>/dev/null || true
    
    log_success "Local images cleaned up"
}

# Main execution
main() {
    log_info "Starting NFT Marketplace deployment process..."
    
    # Check if required environment variables are set
    if [ -z "$DOMAIN_NAME" ]; then
        log_error "DOMAIN_NAME environment variable is required"
        exit 1
    fi
    
    if [ -z "$CONTRACT_ADDRESS" ]; then
        log_warning "CONTRACT_ADDRESS not set, using placeholder"
        export CONTRACT_ADDRESS="0x0000000000000000000000000000000000000000"
    fi
    
    if [ -z "$NFT_TOKEN_ADDRESS" ]; then
        log_warning "NFT_TOKEN_ADDRESS not set, using placeholder"
        export NFT_TOKEN_ADDRESS="0x0000000000000000000000000000000000000000"
    fi
    
    if [ -z "$CHAIN_ID" ]; then
        log_warning "CHAIN_ID not set, using Sepolia (11155111)"
        export CHAIN_ID="11155111"
    fi
    
    if [ -z "$RPC_URL" ]; then
        log_warning "RPC_URL not set, using Sepolia Infura"
        export RPC_URL="https://sepolia.infura.io/v3/YOUR_INFURA_KEY"
    fi
    
    check_prerequisites
    get_aws_account_id
    ecr_login
    
    # Build and push images
    FRONTEND_IMAGE=$(build_and_push_frontend)
    BACKEND_IMAGE=$(build_and_push_backend)
    
    # Save image URIs for deployment
    echo "FRONTEND_IMAGE=$FRONTEND_IMAGE" > .env.images
    echo "BACKEND_IMAGE=$BACKEND_IMAGE" >> .env.images
    
    cleanup_local_images
    
    log_success "Build and push completed successfully!"
    log_info "Frontend image: $FRONTEND_IMAGE"
    log_info "Backend image: $BACKEND_IMAGE"
    log_info "Image URIs saved to .env.images"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --frontend-only)
            FRONTEND_ONLY=true
            shift
            ;;
        --backend-only)
            BACKEND_ONLY=true
            shift
            ;;
        --region)
            AWS_REGION="$2"
            shift 2
            ;;
        --project-name)
            PROJECT_NAME="$2"
            shift 2
            ;;
        --frontend-tag)
            FRONTEND_IMAGE_TAG="$2"
            shift 2
            ;;
        --backend-tag)
            BACKEND_IMAGE_TAG="$2"
            shift 2
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo "Options:"
            echo "  --frontend-only     Build and push only frontend"
            echo "  --backend-only      Build and push only backend"
            echo "  --region REGION     AWS region (default: us-east-1)"
            echo "  --project-name NAME Project name (default: nft-marketplace)"
            echo "  --frontend-tag TAG  Frontend image tag (default: latest)"
            echo "  --backend-tag TAG   Backend image tag (default: latest)"
            echo "  --help             Show this help message"
            echo ""
            echo "Required environment variables:"
            echo "  DOMAIN_NAME        Your domain name"
            echo "  CONTRACT_ADDRESS   Smart contract address (optional)"
            echo "  NFT_TOKEN_ADDRESS  NFT token contract address (optional)"
            echo "  CHAIN_ID          Blockchain chain ID (optional, default: 11155111)"
            echo "  RPC_URL           Blockchain RPC URL (optional)"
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
