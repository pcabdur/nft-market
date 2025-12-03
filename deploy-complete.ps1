# Complete NFT Marketplace Deployment Script

$INSTANCE_IP = "13.204.134.118"
$INSTANCE_NAME = "nft-marketplace-instance"
$REGION = "ap-south-1"
$ACCOUNT_ID = "314146319737"
$PROJECT_NAME = "nft-marketplace"

Write-Host "=== NFT Marketplace Complete Deployment ===" -ForegroundColor Green
Write-Host ""
Write-Host "Instance IP: $INSTANCE_IP" -ForegroundColor Cyan
Write-Host "Instance Name: $INSTANCE_NAME" -ForegroundColor Cyan
Write-Host "Region: $REGION" -ForegroundColor Cyan
Write-Host ""

# Test SSH connection
Write-Host "Testing SSH connection..." -ForegroundColor Blue
$sshTest = ssh -i lightsail-key.pem -o ConnectTimeout=10 -o StrictHostKeyChecking=no ubuntu@$INSTANCE_IP "echo 'SSH connection successful'" 2>$null

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ SSH connection successful!" -ForegroundColor Green
    Write-Host ""
    
    Write-Host "=== DEPLOYMENT COMMANDS ===" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Run these commands to deploy your application:" -ForegroundColor White
    Write-Host ""
    
    Write-Host "1. SSH to your instance:" -ForegroundColor Cyan
    Write-Host "   ssh -i lightsail-key.pem ubuntu@$INSTANCE_IP" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "2. Once connected, run these commands one by one:" -ForegroundColor Cyan
    Write-Host ""
    
    Write-Host "   # Update system" -ForegroundColor White
    Write-Host "   sudo apt update" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "   # Install Docker" -ForegroundColor White
    Write-Host "   curl -fsSL https://get.docker.com -o get-docker.sh" -ForegroundColor Gray
    Write-Host "   sudo sh get-docker.sh" -ForegroundColor Gray
    Write-Host "   sudo usermod -aG docker ubuntu" -ForegroundColor Gray
    Write-Host "   newgrp docker" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "   # Install AWS CLI" -ForegroundColor White
    Write-Host "   sudo apt install awscli -y" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "   # Configure AWS CLI (use your existing credentials)" -ForegroundColor White
    Write-Host "   aws configure set region $REGION" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "   # Login to ECR" -ForegroundColor White
    Write-Host "   aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "   # Run your frontend" -ForegroundColor White
    Write-Host "   docker run -d -p 80:3000 --name frontend --restart unless-stopped $ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com/${PROJECT_NAME}-frontend:latest" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "   # Run your backend" -ForegroundColor White
    Write-Host "   docker run -d -p 8080:8080 --name backend --restart unless-stopped $ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com/${PROJECT_NAME}-backend:latest" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "   # Check running containers" -ForegroundColor White
    Write-Host "   docker ps" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "=== YOUR APPLICATION WILL BE AVAILABLE AT ===" -ForegroundColor Green
    Write-Host "Frontend: http://$INSTANCE_IP" -ForegroundColor Green
    Write-Host "API: http://$INSTANCE_IP:8080" -ForegroundColor Green
    Write-Host ""
    
    Write-Host "=== UPDATE YOUR DOMAIN DNS ===" -ForegroundColor Yellow
    Write-Host "Update your domain pcabdas.biz to point to: $INSTANCE_IP" -ForegroundColor White
    Write-Host ""
    
} else {
    Write-Host "❌ SSH connection failed. Possible issues:" -ForegroundColor Red
    Write-Host "1. Instance might still be starting up" -ForegroundColor Yellow
    Write-Host "2. Security group might not allow SSH" -ForegroundColor Yellow
    Write-Host "3. SSH key might not be correct" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Try again in a few minutes or check the AWS Lightsail console." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== END OF DEPLOYMENT INSTRUCTIONS ===" -ForegroundColor Green
