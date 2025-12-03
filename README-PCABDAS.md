# 🚀 NFT Marketplace Deployment for pcabdas.biz

This is your customized deployment setup for the NFT Marketplace on AWS ap-south-1 region.

## 🎯 Your Configuration

- **Domain**: pcabdas.biz
- **AWS Region**: ap-south-1
- **AWS Account**: 314146319737
- **S3 Bucket**: web3nftmark1
- **DynamoDB Table**: web3metadata
- **Email**: pcabdur@gmail.com

## ⚡ Quick Start (3 Commands)

```bash
# 1. Setup environment
./setup-pcabdas.sh

# 2. Deploy everything
./deploy-pcabdas.sh

# 3. Your app is live at https://pcabdas.biz
```

## 📋 What You Need to Do

### 1. Update Smart Contract Addresses

Edit these files and replace the placeholder addresses:

**frontend/.env.production:**
```bash
VITE_CONTRACT_ADDRESS=0xYourActualContractAddress
VITE_NFT_TOKEN_ADDRESS=0xYourActualNFTTokenAddress
```

**backend/.env.production:**
```bash
CONTRACT_ADDRESS=0xYourActualContractAddress
```

### 2. Update Infura RPC URL

Replace `YOUR_INFURA_KEY` with your actual Infura project key:

**frontend/.env.production:**
```bash
VITE_RPC_URL=https://sepolia.infura.io/v3/YourActualInfuraKey
```

**backend/.env.production:**
```bash
ETHEREUM_RPC_URL=https://sepolia.infura.io/v3/YourActualInfuraKey
```

### 3. Deploy

```bash
./deploy-pcabdas.sh
```

## 🔧 Available Commands

```bash
# Setup environment (run once)
./setup-pcabdas.sh

# Deploy everything
./deploy-pcabdas.sh

# Update application only (after initial deployment)
./deploy-pcabdas.sh --update

# Check deployment status
make status

# View logs
make logs

# Test endpoints
make test DOMAIN_NAME=pcabdas.biz
```

## 💰 Estimated Costs

- **Lightsail Instance**: ~$20/month
- **Route 53**: ~$0.50/month
- **ECR Storage**: ~$1-5/month
- **Total**: ~$22-26/month

## 🔍 Verification

After deployment, test your application:

```bash
# Test frontend
curl -I https://pcabdas.biz

# Test API
curl https://pcabdas.biz/api/health
```

## 🆘 Troubleshooting

### Check AWS Resources
```bash
# Verify S3 bucket
aws s3 ls s3://web3nftmark1

# Verify DynamoDB table
aws dynamodb describe-table --table-name web3metadata

# Check AWS account
aws sts get-caller-identity
```

### View Logs
```bash
# Get Lightsail IP
LIGHTSAIL_IP=$(terraform -chdir=terraform output -raw lightsail_static_ip)

# Connect and view logs
ssh -i ~/.ssh/lightsail-key.pem ubuntu@$LIGHTSAIL_IP
docker-compose logs -f
```

### Common Issues

1. **DNS not working**: Wait 5-10 minutes for DNS propagation
2. **SSL issues**: Check ACM certificate status in AWS Console
3. **Container issues**: Check Docker logs on Lightsail instance

## 📞 Support

If you encounter issues:
1. Check the logs using the commands above
2. Verify your AWS resources exist
3. Ensure your contract addresses are correct
4. Check that your Infura key is valid

## 🧹 Cleanup

To remove all AWS resources:
```bash
cd terraform
terraform destroy
```

---

**Your NFT Marketplace will be live at: https://pcabdas.biz**
