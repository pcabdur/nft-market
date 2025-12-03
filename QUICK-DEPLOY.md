# 🚀 Quick Deployment Guide

This is a simplified deployment guide for getting your NFT Marketplace up and running quickly on AWS.

## ⚡ One-Command Deployment

```bash
# 1. Set your domain name
export DOMAIN_NAME="your-domain.com"

# 2. Run the complete deployment
./scripts/deploy.sh --domain "$DOMAIN_NAME"
```

That's it! The script will handle everything automatically.

## 📋 What You Need

- AWS Account with CLI configured
- Domain name you own
- Smart contract addresses
- Infura RPC URL (optional)

## 🔧 Manual Steps (if needed)

### 1. Environment Setup
```bash
./scripts/setup-env.sh
```

### 2. Build and Push Docker Images
```bash
./scripts/build-and-push.sh
```

### 3. Deploy to AWS
```bash
# For Lightsail (cheaper)
./scripts/deploy-lightsail.sh

# For ECS Fargate (more scalable)
./scripts/deploy-ecs.sh
```

## ✅ Verification

After deployment, test your application:

```bash
# Test frontend
curl -I https://your-domain.com

# Test API
curl https://your-domain.com/api/health
```

## 🔄 Updates

To update your application:

```bash
./scripts/build-and-push.sh
./scripts/deploy.sh --skip-terraform
```

## 💰 Costs

- **Lightsail**: ~$22-26/month
- **ECS Fargate**: ~$48-52/month

## 🆘 Troubleshooting

Check logs:
```bash
# Lightsail
ssh -i ~/.ssh/lightsail-key.pem ubuntu@YOUR_IP
docker-compose logs -f

# ECS
aws logs tail /ecs/nft-marketplace-frontend --follow
```

For detailed information, see [AWS-DEPLOYMENT-GUIDE.md](./AWS-DEPLOYMENT-GUIDE.md).
