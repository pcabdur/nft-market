# Script to update environment files with your actual contract addresses (PowerShell)

Write-Host "Updating environment files with your contract addresses..." -ForegroundColor Blue

# Copy frontend environment
if (Test-Path "frontend.env.production") {
    Copy-Item "frontend.env.production" "frontend\.env.production" -Force
    Write-Host "✅ Updated frontend/.env.production" -ForegroundColor Green
} else {
    Write-Host "❌ frontend.env.production not found" -ForegroundColor Red
}

# Copy backend environment
if (Test-Path "backend.env.production") {
    Copy-Item "backend.env.production" "backend\.env.production" -Force
    Write-Host "✅ Updated backend/.env.production" -ForegroundColor Green
} else {
    Write-Host "❌ backend.env.production not found" -ForegroundColor Red
}

# Update main production environment
$envContent = @"
# Production Environment Configuration for pcabdas.biz
# Domain Configuration
DOMAIN_NAME=pcabdas.biz
CORS_ORIGIN=https://pcabdas.biz

# Docker Images (will be set automatically by build script)
FRONTEND_IMAGE=314146319737.dkr.ecr.ap-south-1.amazonaws.com/nft-marketplace-frontend:latest
BACKEND_IMAGE=314146319737.dkr.ecr.ap-south-1.amazonaws.com/nft-marketplace-backend:latest

# AWS Configuration
AWS_REGION=ap-south-1
AWS_ACCOUNT_ID=314146319737

# S3 Bucket for static assets
S3_BUCKET_NAME=web3nftmark1

# DynamoDB Configuration
DYNAMODB_TABLE_ARN=arn:aws:dynamodb:ap-south-1:314146319737:table/web3metadata

# Blockchain Configuration
CONTRACT_ADDRESS=0xd9145CCE52D386f254917e481eB44e9943F39138
NFT_TOKEN_ADDRESS=0xd9145CCE52D386f254917e481eB44e9943F39138
CHAIN_ID=11155111
RPC_URL=https://sepolia.infura.io/v3/e79f2bfd470b4ee88c5c31285319f25f

# Database Configuration (if using local containers)
DATABASE_URL=postgresql://postgres:pcabdas_secure_db_2024@postgres:5432/nft_marketplace
REDIS_URL=redis://redis:6379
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
"@

$envContent | Out-File -FilePath ".env.production" -Encoding UTF8
Write-Host "✅ Updated .env.production" -ForegroundColor Green

Write-Host ""
Write-Host "🎉 Environment files updated successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "Your configuration:" -ForegroundColor Cyan
Write-Host "- Contract Address: 0xd9145CCE52D386f254917e481eB44e9943F39138" -ForegroundColor White
Write-Host "- NFT Token Address: 0xd9145CCE52D386f254917e481eB44e9943F39138" -ForegroundColor White
Write-Host "- Infura URL: https://sepolia.infura.io/v3/e79f2bfd470b4ee88c5c31285319f25f" -ForegroundColor White
Write-Host ""
Write-Host "Next step: Run .\deploy-pcabdas.ps1 to deploy your application!" -ForegroundColor Yellow
