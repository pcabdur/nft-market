# Manual deployment script for Lightsail instance

Write-Host "=== NFT Marketplace Lightsail Deployment ===" -ForegroundColor Green
Write-Host ""

# Get instance IP
Write-Host "Getting instance IP address..." -ForegroundColor Blue
$instanceInfo = aws lightsail get-instances --region ap-south-1 --query 'instances[?name==`nft-marketplace-instance`]' --output json
$instanceData = $instanceInfo | ConvertFrom-Json

if ($instanceData.Count -eq 0) {
    Write-Host "Instance not found. Please check the instance name." -ForegroundColor Red
    exit 1
}

$instanceIp = $instanceData[0].publicIpAddress
$instanceState = $instanceData[0].state.name

Write-Host "Instance State: $instanceState" -ForegroundColor Yellow
Write-Host "Instance IP: $instanceIp" -ForegroundColor Green
Write-Host ""

if ($instanceState -ne "running") {
    Write-Host "Instance is not running yet. Please wait and try again." -ForegroundColor Red
    exit 1
}

# Download SSH key
Write-Host "Downloading SSH key..." -ForegroundColor Blue
aws lightsail download-default-key-pair --output text --query 'privateKeyBase64' | Out-File -Encoding ASCII lightsail-key.pem
if (Test-Path "lightsail-key.pem") {
    Write-Host "SSH key downloaded successfully" -ForegroundColor Green
} else {
    Write-Host "Failed to download SSH key" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "=== DEPLOYMENT INSTRUCTIONS ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Your Lightsail instance is ready!" -ForegroundColor Green
Write-Host "Instance IP: $instanceIp" -ForegroundColor White
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. SSH to your instance:" -ForegroundColor White
Write-Host "   ssh -i lightsail-key.pem ubuntu@$instanceIp" -ForegroundColor Gray
Write-Host ""
Write-Host "2. Once connected, run these commands:" -ForegroundColor White
Write-Host ""
Write-Host "   # Install Docker" -ForegroundColor Gray
Write-Host "   curl -fsSL https://get.docker.com -o get-docker.sh" -ForegroundColor Gray
Write-Host "   sudo sh get-docker.sh" -ForegroundColor Gray
Write-Host "   sudo usermod -aG docker ubuntu" -ForegroundColor Gray
Write-Host ""
Write-Host "   # Login to ECR" -ForegroundColor Gray
Write-Host "   aws ecr get-login-password --region ap-south-1 | docker login --username AWS --password-stdin 314146319737.dkr.ecr.ap-south-1.amazonaws.com" -ForegroundColor Gray
Write-Host ""
Write-Host "   # Run your application" -ForegroundColor Gray
Write-Host "   docker run -d -p 80:3000 --name frontend 314146319737.dkr.ecr.ap-south-1.amazonaws.com/nft-marketplace-frontend:latest" -ForegroundColor Gray
Write-Host "   docker run -d -p 8080:8080 --name backend 314146319737.dkr.ecr.ap-south-1.amazonaws.com/nft-marketplace-backend:latest" -ForegroundColor Gray
Write-Host ""
Write-Host "3. Your application will be available at:" -ForegroundColor White
Write-Host "   http://$instanceIp" -ForegroundColor Green
Write-Host ""
Write-Host "4. Update your domain DNS to point to: $instanceIp" -ForegroundColor Yellow
Write-Host ""
Write-Host "=== END OF INSTRUCTIONS ===" -ForegroundColor Cyan
