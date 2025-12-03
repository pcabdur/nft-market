# NFT Marketplace AWS Deployment Guide

This guide provides complete instructions for deploying your NFT Marketplace to AWS using Docker containers, ECR, and either AWS Lightsail or ECS Fargate.

## 📋 Prerequisites

Before starting the deployment, ensure you have:

- **AWS Account** with appropriate permissions
- **AWS CLI** installed and configured
- **Terraform** installed (v1.0+)
- **Docker** installed and running
- **Domain name** already owned and ready to use
- **Smart contracts** deployed on Sepolia testnet
- **IPFS metadata** uploaded to Pinata or Web3.Storage

## 🏗️ Architecture Overview

### Option 1: AWS Lightsail (Recommended for cost-effectiveness)
```
Internet → Route 53 → ACM SSL → Lightsail Instance → Docker Containers
```

### Option 2: AWS ECS Fargate (Recommended for scalability)
```
Internet → Route 53 → ACM SSL → ALB → ECS Fargate → Docker Containers
```

## 🚀 Quick Start

### 1. Environment Setup

First, set up your production environment:

```bash
# Run the environment setup script
./scripts/setup-env.sh
```

This will:
- Create production environment files
- Generate secure passwords and API keys
- Prompt for your domain name and contract addresses

### 2. Deploy Infrastructure and Application

```bash
# Set your domain name
export DOMAIN_NAME="your-domain.com"

# Deploy everything (Lightsail by default)
./scripts/deploy.sh --domain "$DOMAIN_NAME"

# Or deploy to ECS Fargate
./scripts/deploy.sh --domain "$DOMAIN_NAME" --deployment-type ecs
```

## 📁 Project Structure

```
nft-marketplace/
├── terraform/                 # Infrastructure as Code
│   ├── main.tf               # Main Terraform configuration
│   ├── variables.tf          # Terraform variables
│   └── terraform.tfvars.example
├── scripts/                  # Deployment scripts
│   ├── build-and-push.sh    # Docker build and ECR push
│   ├── deploy-lightsail.sh  # Lightsail deployment
│   ├── deploy-ecs.sh        # ECS Fargate deployment
│   ├── deploy.sh            # Main deployment orchestrator
│   └── setup-env.sh         # Environment setup
├── docker-compose.prod.yml  # Production Docker Compose
├── nginx.prod.conf          # Production Nginx configuration
└── env.production.example   # Production environment template
```

## 🔧 Detailed Deployment Steps

### Step 1: Prerequisites Setup

#### Install Required Tools

**AWS CLI:**
```bash
# Windows (PowerShell)
winget install Amazon.AWSCLI

# macOS
brew install awscli

# Linux
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
```

**Terraform:**
```bash
# Windows (PowerShell)
winget install HashiCorp.Terraform

# macOS
brew install terraform

# Linux
wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform
```

#### Configure AWS CLI

```bash
aws configure
# Enter your AWS Access Key ID
# Enter your AWS Secret Access Key
# Enter your default region (e.g., us-east-1)
# Enter your default output format (json)
```

### Step 2: Environment Configuration

#### Automatic Setup (Recommended)

```bash
./scripts/setup-env.sh
```

#### Manual Setup

1. **Copy environment files:**
```bash
cp env.production.example .env.production
cp frontend/env.example frontend/.env.production
cp backend/env.example backend/.env.production
```

2. **Update configuration files with your values:**

**`.env.production`:**
```bash
DOMAIN_NAME=your-domain.com
CONTRACT_ADDRESS=0xYourContractAddress
NFT_TOKEN_ADDRESS=0xYourNFTTokenAddress
RPC_URL=https://sepolia.infura.io/v3/YourInfuraKey
# ... other configurations
```

**`frontend/.env.production`:**
```bash
VITE_API_URL=https://your-domain.com/api
VITE_CONTRACT_ADDRESS=0xYourContractAddress
VITE_NFT_TOKEN_ADDRESS=0xYourNFTTokenAddress
VITE_RPC_URL=https://sepolia.infura.io/v3/YourInfuraKey
# ... other configurations
```

**`backend/.env.production`:**
```bash
PORT=8080
ENV=production
CORS_ORIGIN=https://your-domain.com
ETHEREUM_RPC_URL=https://sepolia.infura.io/v3/YourInfuraKey
CONTRACT_ADDRESS=0xYourContractAddress
# ... other configurations
```

### Step 3: Infrastructure Deployment

#### Option A: Lightsail Deployment

```bash
# Set your domain name
export DOMAIN_NAME="your-domain.com"

# Deploy infrastructure
cd terraform
terraform init
terraform plan -var="domain_name=$DOMAIN_NAME" -var="deployment_type=lightsail"
terraform apply -var="domain_name=$DOMAIN_NAME" -var="deployment_type=lightsail"
cd ..
```

#### Option B: ECS Fargate Deployment

```bash
# Set your domain name
export DOMAIN_NAME="your-domain.com"

# Deploy infrastructure
cd terraform
terraform init
terraform plan -var="domain_name=$DOMAIN_NAME" -var="deployment_type=ecs"
terraform apply -var="domain_name=$DOMAIN_NAME" -var="deployment_type=ecs"
cd ..
```

### Step 4: Docker Images Build and Push

```bash
# Build and push to ECR
./scripts/build-and-push.sh
```

This script will:
- Build frontend and backend Docker images
- Push images to AWS ECR
- Save image URIs for deployment

### Step 5: Application Deployment

#### Lightsail Deployment

```bash
# Load image URIs
source .env.images

# Deploy to Lightsail
./scripts/deploy-lightsail.sh
```

#### ECS Fargate Deployment

```bash
# Load image URIs
source .env.images

# Deploy to ECS
./scripts/deploy-ecs.sh
```

### Step 6: DNS and SSL Configuration

The deployment scripts automatically handle:
- Route 53 DNS configuration
- ACM SSL certificate creation and validation
- SSL certificate renewal setup

## 🔍 Verification and Testing

### 1. Check Deployment Status

```bash
# For Lightsail
aws lightsail get-instance --instance-name nft-marketplace-instance

# For ECS
aws ecs describe-services --cluster nft-marketplace-cluster --services nft-marketplace-service
```

### 2. Test Application Endpoints

```bash
# Test frontend
curl -I https://your-domain.com

# Test API
curl https://your-domain.com/api/health

# Test with SSL
curl -I https://your-domain.com
```

### 3. Monitor Logs

```bash
# For Lightsail
ssh -i ~/.ssh/lightsail-key.pem ubuntu@YOUR_LIGHTSAIL_IP
docker-compose logs -f

# For ECS
aws logs tail /ecs/nft-marketplace-frontend --follow
aws logs tail /ecs/nft-marketplace-backend --follow
```

## 🔧 Configuration Options

### Environment Variables

| Variable | Description | Required |
|----------|-------------|----------|
| `DOMAIN_NAME` | Your domain name | Yes |
| `CONTRACT_ADDRESS` | Smart contract address | Yes |
| `NFT_TOKEN_ADDRESS` | NFT token contract address | Yes |
| `RPC_URL` | Blockchain RPC URL | Yes |
| `CHAIN_ID` | Blockchain chain ID | No (default: 11155111) |

### Deployment Options

| Option | Description | Default |
|--------|-------------|---------|
| `--deployment-type` | lightsail or ecs | lightsail |
| `--region` | AWS region | us-east-1 |
| `--domain` | Domain name | Required |

## 💰 Cost Estimation

### Lightsail Option (Recommended for small to medium traffic)
- **Lightsail Instance** (2 vCPU, 4GB RAM): ~$20/month
- **Route 53 Hosted Zone**: $0.50/month
- **ACM Certificate**: Free
- **ECR Storage**: ~$1-5/month
- **Total**: ~$22-26/month

### ECS Fargate Option (Recommended for high traffic)
- **ECS Fargate** (1 vCPU, 2GB RAM): ~$30/month
- **Application Load Balancer**: ~$16/month
- **Route 53 Hosted Zone**: $0.50/month
- **ACM Certificate**: Free
- **ECR Storage**: ~$1-5/month
- **Total**: ~$48-52/month

## 🔄 Updates and Maintenance

### Updating the Application

```bash
# 1. Update your code
git pull origin main

# 2. Rebuild and push images
./scripts/build-and-push.sh

# 3. Redeploy
./scripts/deploy.sh --skip-terraform
```

### SSL Certificate Renewal

SSL certificates are automatically renewed via cron job on Lightsail instances. For ECS, ACM handles renewal automatically.

### Scaling

#### Lightsail Scaling
- Upgrade to a larger Lightsail instance
- Add multiple instances behind a load balancer

#### ECS Scaling
```bash
# Scale service
aws ecs update-service --cluster nft-marketplace-cluster --service nft-marketplace-service --desired-count 3
```

## 🛠️ Troubleshooting

### Common Issues

#### 1. DNS Not Propagating
```bash
# Check DNS propagation
nslookup your-domain.com
dig your-domain.com
```

#### 2. SSL Certificate Issues
```bash
# Check certificate status
aws acm describe-certificate --certificate-arn YOUR_CERT_ARN

# Manually validate DNS records
aws route53 list-resource-record-sets --hosted-zone-id YOUR_ZONE_ID
```

#### 3. Container Health Issues
```bash
# Check container logs
docker logs container_name

# Check health endpoints
curl http://localhost:8080/health
curl http://localhost:3000
```

#### 4. ECR Push Failures
```bash
# Re-authenticate with ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin YOUR_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com
```

### Log Locations

#### Lightsail
- Application logs: `docker-compose logs`
- Nginx logs: `/home/ubuntu/nft-marketplace/logs/nginx/`
- System logs: `/var/log/syslog`

#### ECS Fargate
- Application logs: CloudWatch Logs
- ALB logs: S3 bucket (if enabled)

## 🔒 Security Best Practices

### 1. Environment Variables
- Never commit `.env.production` files
- Use strong, unique passwords
- Rotate API keys regularly

### 2. Network Security
- Security groups restrict access
- SSL/TLS encryption in transit
- VPC isolation for ECS deployments

### 3. Container Security
- Use minimal base images
- Regular security updates
- Non-root user execution

### 4. Monitoring
- CloudWatch alarms for critical metrics
- Log aggregation and monitoring
- Regular security audits

## 🧹 Cleanup

To remove all AWS resources:

```bash
cd terraform
terraform destroy -var="domain_name=your-domain.com" -var="deployment_type=lightsail"
```

## 📞 Support

For issues and questions:
1. Check the troubleshooting section
2. Review AWS documentation
3. Check container logs
4. Verify environment configuration

## 📚 Additional Resources

- [AWS Lightsail Documentation](https://docs.aws.amazon.com/lightsail/)
- [AWS ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [Docker Documentation](https://docs.docker.com/)
- [Terraform Documentation](https://www.terraform.io/docs)
- [Route 53 Documentation](https://docs.aws.amazon.com/route53/)

---

**Note**: This deployment guide assumes you have basic knowledge of AWS services, Docker, and web development. For production deployments, consider additional monitoring, backup, and disaster recovery strategies.
