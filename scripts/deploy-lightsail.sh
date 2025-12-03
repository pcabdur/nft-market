#!/bin/bash

# NFT Marketplace Lightsail Deployment Script
# This script deploys the application to AWS Lightsail

set -e

# Configuration
PROJECT_NAME="${PROJECT_NAME:-nft-marketplace}"
AWS_REGION="${AWS_REGION:-us-east-1}"
INSTANCE_NAME="${INSTANCE_NAME:-nft-marketplace-instance}"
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

# Get Lightsail instance IP
get_instance_ip() {
    log_info "Getting Lightsail instance IP..."
    
    INSTANCE_IP=$(aws lightsail get-instance --instance-name $INSTANCE_NAME --query 'instance.publicIpAddress' --output text 2>/dev/null)
    
    if [ $? -eq 0 ] && [ "$INSTANCE_IP" != "None" ] && [ "$INSTANCE_IP" != "" ]; then
        log_success "Instance IP: $INSTANCE_IP"
    else
        log_error "Failed to get instance IP or instance not found"
        exit 1
    fi
}

# Setup SSH connection
setup_ssh() {
    log_info "Setting up SSH connection..."
    
    # Check if SSH key exists
    if [ ! -f ~/.ssh/lightsail-key.pem ]; then
        log_info "Downloading Lightsail SSH key..."
        aws lightsail download-default-key-pair --output text --query 'privateKeyBase64' | base64 --decode > ~/.ssh/lightsail-key.pem
        chmod 600 ~/.ssh/lightsail-key.pem
    fi
    
    # Test SSH connection
    if ssh -i ~/.ssh/lightsail-key.pem -o ConnectTimeout=10 -o StrictHostKeyChecking=no ubuntu@$INSTANCE_IP "echo 'SSH connection successful'" 2>/dev/null; then
        log_success "SSH connection established"
    else
        log_error "Failed to establish SSH connection"
        exit 1
    fi
}

# Install Docker on Lightsail instance
install_docker() {
    log_info "Installing Docker on Lightsail instance..."
    
    ssh -i ~/.ssh/lightsail-key.pem ubuntu@$INSTANCE_IP << 'EOF'
        # Update system
        sudo apt update
        
        # Install Docker
        if ! command -v docker &> /dev/null; then
            curl -fsSL https://get.docker.com -o get-docker.sh
            sudo sh get-docker.sh
            sudo usermod -aG docker ubuntu
        fi
        
        # Install Docker Compose
        if ! command -v docker-compose &> /dev/null; then
            sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
            sudo chmod +x /usr/local/bin/docker-compose
        fi
        
        echo "Docker installation completed"
EOF
    
    log_success "Docker installation completed"
}

# Configure AWS CLI on Lightsail instance
configure_aws_cli() {
    log_info "Configuring AWS CLI on Lightsail instance..."
    
    ssh -i ~/.ssh/lightsail-key.pem ubuntu@$INSTANCE_IP << EOF
        # Install AWS CLI
        if ! command -v aws &> /dev/null; then
            curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
            unzip awscliv2.zip
            sudo ./aws/install
            rm -rf aws awscliv2.zip
        fi
        
        # Configure AWS CLI (using instance profile)
        aws configure set region $AWS_REGION
        aws configure set output json
        
        echo "AWS CLI configured"
EOF
    
    log_success "AWS CLI configured"
}

# Create docker-compose configuration
create_docker_compose() {
    log_info "Creating docker-compose configuration..."
    
    ssh -i ~/.ssh/lightsail-key.pem ubuntu@$INSTANCE_IP << EOF
        # Create application directory
        mkdir -p /home/ubuntu/nft-marketplace
        cd /home/ubuntu/nft-marketplace
        
        # Create docker-compose.yml
        cat > docker-compose.yml << 'DOCKER_COMPOSE_EOF'
version: '3.8'

services:
  backend:
    image: $BACKEND_IMAGE
    ports:
      - "8080:8080"
    environment:
      - PORT=8080
      - ENV=production
      - CORS_ORIGIN=https://$DOMAIN_NAME
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  frontend:
    image: $FRONTEND_IMAGE
    ports:
      - "3000:3000"
    restart: unless-stopped
    depends_on:
      - backend

  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf:ro
      - ./ssl:/etc/nginx/ssl:ro
    restart: unless-stopped
    depends_on:
      - frontend
      - backend

DOCKER_COMPOSE_EOF

        # Create nginx configuration
        cat > nginx.conf << 'NGINX_EOF'
events {
    worker_connections 1024;
}

http {
    upstream frontend {
        server frontend:3000;
    }
    
    upstream backend {
        server backend:8080;
    }

    # Redirect HTTP to HTTPS
    server {
        listen 80;
        server_name $DOMAIN_NAME www.$DOMAIN_NAME;
        return 301 https://\$server_name\$request_uri;
    }

    # HTTPS server
    server {
        listen 443 ssl http2;
        server_name $DOMAIN_NAME www.$DOMAIN_NAME;

        # SSL configuration
        ssl_certificate /etc/nginx/ssl/cert.pem;
        ssl_certificate_key /etc/nginx/ssl/key.pem;
        ssl_protocols TLSv1.2 TLSv1.3;
        ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES256-GCM-SHA384;
        ssl_prefer_server_ciphers off;

        # Security headers
        add_header Strict-Transport-Security "max-age=63072000" always;
        add_header X-Frame-Options DENY;
        add_header X-Content-Type-Options nosniff;
        add_header X-XSS-Protection "1; mode=block";

        # Frontend
        location / {
            proxy_pass http://frontend;
            proxy_set_header Host \$host;
            proxy_set_header X-Real-IP \$remote_addr;
            proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto \$scheme;
        }

        # Backend API
        location /api/ {
            proxy_pass http://backend/;
            proxy_set_header Host \$host;
            proxy_set_header X-Real-IP \$remote_addr;
            proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto \$scheme;
        }
    }
}
NGINX_EOF

        # Create SSL directory
        mkdir -p ssl
        
        echo "Docker compose configuration created"
EOF
    
    log_success "Docker compose configuration created"
}

# Setup SSL certificates
setup_ssl() {
    log_info "Setting up SSL certificates..."
    
    ssh -i ~/.ssh/lightsail-key.pem ubuntu@$INSTANCE_IP << EOF
        cd /home/ubuntu/nft-marketplace
        
        # Install certbot
        sudo apt update
        sudo apt install -y certbot
        
        # Stop nginx temporarily for certificate generation
        docker-compose stop nginx
        
        # Generate SSL certificate
        sudo certbot certonly --standalone -d $DOMAIN_NAME -d www.$DOMAIN_NAME --non-interactive --agree-tos --email admin@$DOMAIN_NAME
        
        # Copy certificates to nginx directory
        sudo cp /etc/letsencrypt/live/$DOMAIN_NAME/fullchain.pem ./ssl/cert.pem
        sudo cp /etc/letsencrypt/live/$DOMAIN_NAME/privkey.pem ./ssl/key.pem
        sudo chown ubuntu:ubuntu ./ssl/cert.pem ./ssl/key.pem
        
        echo "SSL certificates setup completed"
EOF
    
    log_success "SSL certificates setup completed"
}

# Deploy application
deploy_application() {
    log_info "Deploying application..."
    
    ssh -i ~/.ssh/lightsail-key.pem ubuntu@$INSTANCE_IP << EOF
        cd /home/ubuntu/nft-marketplace
        
        # Login to ECR
        aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin \$(echo $FRONTEND_IMAGE | cut -d'/' -f1)
        
        # Pull latest images
        docker-compose pull
        
        # Start services
        docker-compose up -d
        
        # Wait for services to be healthy
        sleep 30
        
        # Check service status
        docker-compose ps
        
        echo "Application deployment completed"
EOF
    
    log_success "Application deployed successfully"
}

# Setup SSL renewal
setup_ssl_renewal() {
    log_info "Setting up SSL certificate renewal..."
    
    ssh -i ~/.ssh/lightsail-key.pem ubuntu@$INSTANCE_IP << 'EOF'
        # Create renewal script
        sudo tee /etc/cron.d/ssl-renewal << 'CRON_EOF'
0 2 * * * root certbot renew --quiet --post-hook "cd /home/ubuntu/nft-marketplace && cp /etc/letsencrypt/live/*/fullchain.pem ./ssl/cert.pem && cp /etc/letsencrypt/live/*/privkey.pem ./ssl/key.pem && docker-compose restart nginx"
CRON_EOF

        echo "SSL renewal setup completed"
EOF
    
    log_success "SSL renewal setup completed"
}

# Main execution
main() {
    log_info "Starting Lightsail deployment..."
    
    check_prerequisites
    get_instance_ip
    setup_ssh
    install_docker
    configure_aws_cli
    create_docker_compose
    setup_ssl
    deploy_application
    setup_ssl_renewal
    
    log_success "Lightsail deployment completed successfully!"
    log_info "Your application is available at: https://$DOMAIN_NAME"
    log_info "Instance IP: $INSTANCE_IP"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --instance-name)
            INSTANCE_NAME="$2"
            shift 2
            ;;
        --region)
            AWS_REGION="$2"
            shift 2
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo "Options:"
            echo "  --instance-name NAME Lightsail instance name (default: nft-marketplace-instance)"
            echo "  --region REGION      AWS region (default: us-east-1)"
            echo "  --help              Show this help message"
            echo ""
            echo "Required environment variables:"
            echo "  DOMAIN_NAME         Your domain name"
            echo "  FRONTEND_IMAGE      Frontend Docker image URI"
            echo "  BACKEND_IMAGE       Backend Docker image URI"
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
