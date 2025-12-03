#!/bin/bash

# Environment Setup Script
# This script helps set up the production environment configuration

set -e

# Configuration
PROJECT_NAME="${PROJECT_NAME:-nft-marketplace}"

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

# Generate random string
generate_random_string() {
    openssl rand -base64 32 | tr -d "=+/" | cut -c1-25
}

# Setup production environment
setup_production_env() {
    log_info "Setting up production environment configuration..."
    
    # Copy example file
    if [ ! -f .env.production ]; then
        cp env.production.example .env.production
        log_success "Created .env.production from example"
    else
        log_warning ".env.production already exists"
    fi
    
    # Prompt for domain name
    read -p "Enter your domain name: " DOMAIN_NAME
    if [ -z "$DOMAIN_NAME" ]; then
        log_error "Domain name is required"
        exit 1
    fi
    
    # Prompt for smart contract addresses
    read -p "Enter your marketplace contract address (or press Enter to use placeholder): " CONTRACT_ADDRESS
    read -p "Enter your NFT token contract address (or press Enter to use placeholder): " NFT_TOKEN_ADDRESS
    read -p "Enter your Infura RPC URL (or press Enter to use placeholder): " RPC_URL
    
    # Generate secure passwords and keys
    POSTGRES_PASSWORD=$(generate_random_string)
    REDIS_PASSWORD=$(generate_random_string)
    API_KEY=$(generate_random_string)
    JWT_SECRET=$(generate_random_string)
    ENCRYPTION_KEY=$(generate_random_string)
    
    # Update .env.production
    sed -i.bak "s/your-domain.com/$DOMAIN_NAME/g" .env.production
    sed -i.bak "s/0x0000000000000000000000000000000000000000/$CONTRACT_ADDRESS/g" .env.production
    sed -i.bak "s/your_secure_password/$POSTGRES_PASSWORD/g" .env.production
    sed -i.bak "s/your_redis_password/$REDIS_PASSWORD/g" .env.production
    sed -i.bak "s/your_secure_api_key/$API_KEY/g" .env.production
    sed -i.bak "s/your_jwt_secret_here/$JWT_SECRET/g" .env.production
    sed -i.bak "s/your_encryption_key_here/$ENCRYPTION_KEY/g" .env.production
    
    if [ ! -z "$NFT_TOKEN_ADDRESS" ]; then
        sed -i.bak "s/0x0000000000000000000000000000000000000000/$NFT_TOKEN_ADDRESS/g" .env.production
    fi
    
    if [ ! -z "$RPC_URL" ]; then
        sed -i.bak "s|https://sepolia.infura.io/v3/YOUR_INFURA_KEY|$RPC_URL|g" .env.production
    fi
    
    # Clean up backup files
    rm -f .env.production.bak
    
    log_success "Production environment configuration updated"
    log_info "Please review .env.production and update any remaining placeholder values"
}

# Setup frontend environment
setup_frontend_env() {
    log_info "Setting up frontend environment configuration..."
    
    if [ ! -f frontend/.env.production ]; then
        cp frontend/env.example frontend/.env.production
        log_success "Created frontend/.env.production from example"
    else
        log_warning "frontend/.env.production already exists"
    fi
    
    # Update frontend environment with domain name
    if [ ! -z "$DOMAIN_NAME" ]; then
        sed -i.bak "s|http://localhost:8080|https://$DOMAIN_NAME/api|g" frontend/.env.production
        rm -f frontend/.env.production.bak
    fi
    
    log_success "Frontend environment configuration updated"
}

# Setup backend environment
setup_backend_env() {
    log_info "Setting up backend environment configuration..."
    
    if [ ! -f backend/.env.production ]; then
        cp backend/env.example backend/.env.production
        log_success "Created backend/.env.production from example"
    else
        log_warning "backend/.env.production already exists"
    fi
    
    # Update backend environment with domain name
    if [ ! -z "$DOMAIN_NAME" ]; then
        sed -i.bak "s|http://localhost:3000|https://$DOMAIN_NAME|g" backend/.env.production
        rm -f backend/.env.production.bak
    fi
    
    log_success "Backend environment configuration updated"
}

# Display summary
display_summary() {
    log_success "Environment setup completed!"
    echo ""
    echo "=================================="
    echo "ENVIRONMENT SETUP SUMMARY"
    echo "=================================="
    echo "Domain: $DOMAIN_NAME"
    echo "Contract Address: ${CONTRACT_ADDRESS:-Not set}"
    echo "NFT Token Address: ${NFT_TOKEN_ADDRESS:-Not set}"
    echo ""
    echo "Generated secure values:"
    echo "- Database password: $POSTGRES_PASSWORD"
    echo "- Redis password: $REDIS_PASSWORD"
    echo "- API key: $API_KEY"
    echo "- JWT secret: $JWT_SECRET"
    echo "- Encryption key: $ENCRYPTION_KEY"
    echo ""
    echo "Files created/updated:"
    echo "- .env.production"
    echo "- frontend/.env.production"
    echo "- backend/.env.production"
    echo ""
    echo "Next steps:"
    echo "1. Review all environment files"
    echo "2. Update smart contract addresses if needed"
    echo "3. Configure IPFS settings"
    echo "4. Run deployment: ./scripts/deploy.sh"
}

# Main execution
main() {
    log_info "Starting environment setup..."
    
    setup_production_env
    setup_frontend_env
    setup_backend_env
    display_summary
}

# Execute main function
main
