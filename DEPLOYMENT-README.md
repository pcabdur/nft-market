# 🚀 NFT Marketplace AWS Deployment

Complete deployment solution for your NFT Marketplace on AWS with Docker, ECR, and either Lightsail or ECS Fargate.

## 🎯 What This Provides

- **Docker containerization** for both frontend and backend
- **AWS ECR** for Docker image storage
- **Route 53** for DNS management
- **ACM SSL certificates** for HTTPS
- **Two deployment options**:
  - **AWS Lightsail** (cost-effective, ~$22-26/month)
  - **AWS ECS Fargate** (scalable, ~$48-52/month)
- **Infrastructure as Code** with Terraform
- **Automated deployment scripts**
- **Production-ready configurations**

## ⚡ Quick Start

```bash
# 1. Set your domain name
export DOMAIN_NAME="your-domain.com"

# 2. Deploy everything
./scripts/deploy.sh --domain "$DOMAIN_NAME"

# 3. That's it! Your app is live at https://your-domain.com
```

## 📁 What's Included

### Infrastructure (`terraform/`)
- **ECR repositories** for Docker images
- **Route 53** hosted zone and DNS records
- **ACM SSL certificate** with automatic validation
- **Lightsail instance** or **ECS cluster** with ALB
- **Security groups** and networking

### Deployment Scripts (`scripts/`)
- **`deploy.sh`** - Main orchestrator script
- **`build-and-push.sh`** - Docker build and ECR push
- **`deploy-lightsail.sh`** - Lightsail deployment
- **`deploy-ecs.sh`** - ECS Fargate deployment
- **`setup-env.sh`** - Environment configuration

### Production Configs
- **`docker-compose.prod.yml`** - Production Docker Compose
- **`nginx.prod.conf`** - Production Nginx configuration
- **`.env.production`** - Production environment variables

## 🔧 Prerequisites

Before deploying, ensure you have:

- ✅ **AWS Account** with CLI configured
- ✅ **Domain name** you own
- ✅ **Smart contracts** deployed on Sepolia
- ✅ **IPFS metadata** uploaded
- ✅ **Required tools**: AWS CLI, Terraform, Docker

## 🚀 Deployment Options

### Option 1: Lightsail (Recommended for most users)
```bash
export DOMAIN_NAME="your-domain.com"
./scripts/deploy.sh --domain "$DOMAIN_NAME" --deployment-type lightsail
```

**Pros:**
- Lower cost (~$22-26/month)
- Simpler setup
- Good for small to medium traffic

### Option 2: ECS Fargate (Recommended for high traffic)
```bash
export DOMAIN_NAME="your-domain.com"
./scripts/deploy.sh --domain "$DOMAIN_NAME" --deployment-type ecs
```

**Pros:**
- Auto-scaling
- Better for high traffic
- More AWS-native services

## 📋 Step-by-Step Deployment

### 1. Environment Setup
```bash
# Interactive setup
./scripts/setup-env.sh

# Or manual setup
cp env.production.example .env.production
# Edit .env.production with your values
```

### 2. Deploy Infrastructure
```bash
cd terraform
terraform init
terraform apply -var="domain_name=your-domain.com"
cd ..
```

### 3. Build and Push Images
```bash
./scripts/build-and-push.sh
```

### 4. Deploy Application
```bash
# For Lightsail
./scripts/deploy-lightsail.sh

# For ECS
./scripts/deploy-ecs.sh
```

## 🔍 Verification

After deployment, verify everything works:

```bash
# Test frontend
curl -I https://your-domain.com

# Test API
curl https://your-domain.com/api/health

# Check SSL
openssl s_client -connect your-domain.com:443 -servername your-domain.com
```

## 🔄 Updates

To update your application:

```bash
# Quick update (skip infrastructure)
./scripts/deploy.sh --skip-terraform --domain "your-domain.com"

# Or use the Makefile
make update DOMAIN_NAME=your-domain.com
```

## 💰 Cost Breakdown

### Lightsail Option
- Lightsail Instance (2 vCPU, 4GB): ~$20/month
- Route 53 Hosted Zone: $0.50/month
- ACM Certificate: Free
- ECR Storage: ~$1-5/month
- **Total: ~$22-26/month**

### ECS Fargate Option
- ECS Fargate (1 vCPU, 2GB): ~$30/month
- Application Load Balancer: ~$16/month
- Route 53 Hosted Zone: $0.50/month
- ACM Certificate: Free
- ECR Storage: ~$1-5/month
- **Total: ~$48-52/month**

## 🛠️ Management Commands

Using the Makefile for easier management:

```bash
# Setup environment
make setup DOMAIN_NAME=your-domain.com

# Deploy application
make deploy DOMAIN_NAME=your-domain.com

# Check status
make status

# View logs
make logs

# Test endpoints
make test DOMAIN_NAME=your-domain.com

# Update deployment
make update DOMAIN_NAME=your-domain.com

# Clean up
make clean

# Destroy infrastructure
make destroy DOMAIN_NAME=your-domain.com
```

## 🔧 Configuration

### Required Environment Variables
```bash
DOMAIN_NAME=your-domain.com          # Your domain name
CONTRACT_ADDRESS=0x...               # Smart contract address
NFT_TOKEN_ADDRESS=0x...              # NFT token contract address
RPC_URL=https://...                  # Blockchain RPC URL
```

### Optional Environment Variables
```bash
CHAIN_ID=11155111                    # Blockchain chain ID
AWS_REGION=us-east-1                 # AWS region
DEPLOYMENT_TYPE=lightsail            # lightsail or ecs
```

## 🔒 Security Features

- **HTTPS encryption** with SSL certificates
- **Security headers** (HSTS, CSP, etc.)
- **Rate limiting** on API endpoints
- **VPC isolation** for ECS deployments
- **Secure environment variables**
- **Non-root container execution**

## 📊 Monitoring

### Logs
- **Lightsail**: SSH to instance and run `docker-compose logs -f`
- **ECS**: CloudWatch Logs via AWS CLI or console

### Health Checks
- Backend: `/api/health` endpoint
- Frontend: Root path `/`
- SSL certificate monitoring

## 🆘 Troubleshooting

### Common Issues

**DNS not working:**
```bash
# Check DNS propagation
nslookup your-domain.com
dig your-domain.com
```

**SSL certificate issues:**
```bash
# Check certificate status
aws acm describe-certificate --certificate-arn YOUR_CERT_ARN
```

**Container health issues:**
```bash
# Check logs
docker logs container_name
# Test health endpoint
curl http://localhost:8080/health
```

### Getting Help

1. Check the [AWS-DEPLOYMENT-GUIDE.md](./AWS-DEPLOYMENT-GUIDE.md) for detailed instructions
2. Review container logs for errors
3. Verify environment configuration
4. Check AWS service status

## 🧹 Cleanup

To remove all AWS resources:

```bash
cd terraform
terraform destroy -var="domain_name=your-domain.com"
```

## 📚 Additional Resources

- [AWS Lightsail Documentation](https://docs.aws.amazon.com/lightsail/)
- [AWS ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [Docker Documentation](https://docs.docker.com/)
- [Terraform Documentation](https://www.terraform.io/docs)
- [Route 53 Documentation](https://docs.aws.amazon.com/route53/)

---

**Need help?** Check the troubleshooting section or review the detailed [AWS-DEPLOYMENT-GUIDE.md](./AWS-DEPLOYMENT-GUIDE.md).
