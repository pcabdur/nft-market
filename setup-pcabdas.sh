#!/bin/bash

# Quick setup script for pcabdas.biz NFT Marketplace

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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
    
    # Check AWS CLI
    if ! command -v aws &> /dev/null; then
        log_error "AWS CLI is not installed"
        exit 1
    fi
    
    # Check Terraform
    if ! command -v terraform &> /dev/null; then
        log_error "Terraform is not installed"
        exit 1
    fi
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed"
        exit 1
    fi
    
    log_success "All prerequisites are installed"
}

# Configure AWS CLI
configure_aws() {
    log_info "Configuring AWS CLI for ap-south-1..."
    
    # Check if already configured
    if aws sts get-caller-identity >/dev/null 2>&1; then
        log_success "AWS CLI is already configured"
        CURRENT_ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
        log_info "Current AWS Account: $CURRENT_ACCOUNT"
    else
        log_info "Please configure your AWS CLI:"
        aws configure
    fi
    
    # Set region
    aws configure set region ap-south-1
    log_success "AWS region set to ap-south-1"
}

# Setup environment files
setup_environment() {
    log_info "Setting up environment files..."
    
    # Create production environment file
    cat > .env.production << 'EOF'
# Production Environment Configuration for pcabdas.biz
DOMAIN_NAME=pcabdas.biz
CORS_ORIGIN=https://pcabdas.biz
AWS_REGION=ap-south-1
AWS_ACCOUNT_ID=314146319737
S3_BUCKET_NAME=web3nftmark1
DYNAMODB_TABLE_ARN=arn:aws:dynamodb:ap-south-1:314146319737:table/web3metadata

# Blockchain Configuration (update with your actual values)
CONTRACT_ADDRESS=0x0000000000000000000000000000000000000000
NFT_TOKEN_ADDRESS=0x0000000000000000000000000000000000000000
CHAIN_ID=11155111
RPC_URL=https://sepolia.infura.io/v3/YOUR_INFURA_KEY

# Database Configuration
POSTGRES_DB=nft_marketplace
POSTGRES_USER=postgres
POSTGRES_PASSWORD=pcabdas_secure_db_2024
REDIS_PASSWORD=pcabdas_secure_redis_2024

# API Configuration
API_KEY=pcabdas_api_key_2024
JWT_SECRET=pcabdas_jwt_secret_2024
ENCRYPTION_KEY=pcabdas_encryption_key_2024

# IPFS Configuration
IPFS_GATEWAY=https://ipfs.io/ipfs/
IPFS_API_KEY=your_ipfs_api_key_here

# Logging Configuration
LOG_LEVEL=info
LOG_FORMAT=json
EOF

    # Create frontend environment file
    cat > frontend/.env.production << 'EOF'
# API Configuration
VITE_API_URL=https://pcabdas.biz/api
VITE_API_VERSION=v1

# Blockchain Configuration (update with your actual values)
VITE_CONTRACT_ADDRESS=0x0000000000000000000000000000000000000000
VITE_NFT_TOKEN_ADDRESS=0x0000000000000000000000000000000000000000
VITE_CHAIN_ID=11155111
VITE_RPC_URL=https://sepolia.infura.io/v3/YOUR_INFURA_KEY

# App Configuration
VITE_APP_NAME=NFT Marketplace
VITE_APP_DESCRIPTION=A decentralized NFT marketplace

# AWS Configuration
VITE_AWS_REGION=ap-south-1
VITE_S3_BUCKET=web3nftmark1
EOF

    # Create backend environment file
    cat > backend/.env.production << 'EOF'
# Server Configuration
PORT=8080
ENV=production

# Database Configuration
DATABASE_URL=postgresql://postgres:pcabdas_secure_db_2024@postgres:5432/nft_marketplace
REDIS_URL=redis://redis:6379

# Blockchain Configuration (update with your actual values)
ETHEREUM_RPC_URL=https://sepolia.infura.io/v3/YOUR_INFURA_KEY
CONTRACT_ADDRESS=0x0000000000000000000000000000000000000000
PRIVATE_KEY=your_private_key_here

# API Configuration
CORS_ORIGIN=https://pcabdas.biz
API_KEY=pcabdas_api_key_2024

# IPFS Configuration
IPFS_GATEWAY=https://ipfs.io/ipfs/
IPFS_API_KEY=your_ipfs_api_key_here

# Security Configuration
JWT_SECRET=pcabdas_jwt_secret_2024
ENCRYPTION_KEY=pcabdas_encryption_key_2024

# Logging Configuration
LOG_LEVEL=info
LOG_FORMAT=json
EOF

    log_success "Environment files created"
}

# Display next steps
display_next_steps() {
    log_success "Setup completed successfully!"
    echo ""
    echo "=================================="
    echo "NEXT STEPS"
    echo "=================================="
    echo ""
    echo "1. Update your smart contract addresses:"
    echo "   - Edit frontend/.env.production"
    echo "   - Edit backend/.env.production"
    echo "   - Replace 0x0000000000000000000000000000000000000000 with your actual addresses"
    echo ""
    echo "2. Update your Infura RPC URL:"
    echo "   - Replace YOUR_INFURA_KEY with your actual Infura project key"
    echo ""
    echo "3. Deploy your application:"
    echo "   ./deploy-pcabdas.sh"
    echo ""
    echo "4. Your application will be available at:"
    echo "   https://pcabdas.biz"
    echo ""
    echo "Configuration Summary:"
    echo "- Domain: pcabdas.biz"
    echo "- AWS Region: ap-south-1"
    echo "- AWS Account: 314146319737"
    echo "- S3 Bucket: web3nftmark1"
    echo "- DynamoDB Table: web3metadata"
    echo ""
}

# Main execution
main() {
    log_info "Setting up NFT Marketplace for pcabdas.biz..."
    
    check_prerequisites
    configure_aws
    setup_environment
    display_next_steps
}

# Execute main function
main
