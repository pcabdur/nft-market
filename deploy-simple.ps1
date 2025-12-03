# Simplified NFT Marketplace Deployment Script for pcabdas.biz (PowerShell)
# This version skips SSL certificate validation to avoid timeout issues

param(
    [switch]$Update
)

# Your specific configuration
$DOMAIN_NAME = "pcabdas.biz"
$AWS_REGION = "ap-south-1"
$AWS_ACCOUNT_ID = "314146319737"
$S3_BUCKET = "web3nftmark1"
$PROJECT_NAME = "nft-marketplace"

# Logging functions
function Log-Info($message) {
    Write-Host "[INFO] $message" -ForegroundColor Blue
}

function Log-Success($message) {
    Write-Host "[SUCCESS] $message" -ForegroundColor Green
}

function Log-Warning($message) {
    Write-Host "[WARNING] $message" -ForegroundColor Yellow
}

function Log-Error($message) {
    Write-Host "[ERROR] $message" -ForegroundColor Red
}

# Check AWS CLI configuration
function Check-AwsConfig {
    Log-Info "Checking AWS CLI configuration..."
    
    try {
        $callerIdentity = aws sts get-caller-identity 2>$null
        if ($LASTEXITCODE -ne 0) {
            throw "AWS CLI not configured"
        }
        
        $currentAccount = aws sts get-caller-identity --query Account --output text 2>$null
        if ($currentAccount -ne $AWS_ACCOUNT_ID) {
            Log-Warning "AWS Account ID mismatch. Expected: $AWS_ACCOUNT_ID, Current: $currentAccount"
        }
        
        Log-Success "AWS CLI configuration verified"
    }
    catch {
        Log-Error "AWS CLI not configured or credentials invalid"
        Log-Info "Please run: aws configure"
        exit 1
    }
}

# Create ECR repositories manually
function Create-ECR-Repositories {
    Log-Info "Creating ECR repositories..."
    
    # Create frontend repository
    try {
        aws ecr create-repository --repository-name "${PROJECT_NAME}-frontend" --region $AWS_REGION 2>$null
        if ($LASTEXITCODE -eq 0) {
            Log-Success "Frontend ECR repository created"
        } else {
            Log-Info "Frontend ECR repository already exists"
        }
    }
    catch {
        Log-Info "Frontend ECR repository already exists"
    }
    
    # Create backend repository
    try {
        aws ecr create-repository --repository-name "${PROJECT_NAME}-backend" --region $AWS_REGION 2>$null
        if ($LASTEXITCODE -eq 0) {
            Log-Success "Backend ECR repository created"
        } else {
            Log-Info "Backend ECR repository already exists"
        }
    }
    catch {
        Log-Info "Backend ECR repository already exists"
    }
}

# Build and push Docker images
function Build-AndPushImages {
    Log-Info "Building and pushing Docker images..."
    
    if (Test-Path "build-and-push.ps1") {
        & ".\build-and-push.ps1"
        if ($LASTEXITCODE -eq 0) {
            Log-Success "Docker images built and pushed successfully"
        } else {
            Log-Error "Failed to build and push Docker images"
            exit 1
        }
    } else {
        Log-Error "build-and-push.ps1 not found"
        exit 1
    }
}

# Create Lightsail instance
function Create-Lightsail-Instance {
    Log-Info "Creating Lightsail instance..."
    
    # Create static IP
    try {
        aws lightsail allocate-static-ip --static-ip-name "${PROJECT_NAME}-static-ip" --region $AWS_REGION 2>$null
        if ($LASTEXITCODE -eq 0) {
            Log-Success "Static IP allocated"
        } else {
            Log-Info "Static IP already exists"
        }
    }
    catch {
        Log-Info "Static IP already exists"
    }
    
    # Create instance
    try {
        aws lightsail create-instances `
            --instance-names "${PROJECT_NAME}-instance" `
            --availability-zone "${AWS_REGION}a" `
            --blueprint-id "ubuntu_20_04" `
            --bundle-id "small_3_1" `
            --region $AWS_REGION 2>$null
        
        if ($LASTEXITCODE -eq 0) {
            Log-Success "Lightsail instance created"
        } else {
            Log-Info "Lightsail instance already exists"
        }
    }
    catch {
        Log-Info "Lightsail instance already exists"
    }
    
    # Attach static IP
    try {
        aws lightsail attach-static-ip `
            --static-ip-name "${PROJECT_NAME}-static-ip" `
            --instance-name "${PROJECT_NAME}-instance" `
            --region $AWS_REGION 2>$null
        
        if ($LASTEXITCODE -eq 0) {
            Log-Success "Static IP attached to instance"
        } else {
            Log-Info "Static IP already attached"
        }
    }
    catch {
        Log-Info "Static IP already attached"
    }
}

# Get Lightsail IP
function Get-Lightsail-IP {
    Log-Info "Getting Lightsail instance IP..."
    
    try {
        $staticIP = aws lightsail get-static-ip --static-ip-name "${PROJECT_NAME}-static-ip" --query 'staticIp.ipAddress' --output text --region $AWS_REGION 2>$null
        if ($staticIP -and $staticIP -ne "None") {
            Log-Success "Lightsail IP: $staticIP"
            return $staticIP
        } else {
            Log-Warning "Could not get Lightsail IP"
            return $null
        }
    }
    catch {
        Log-Warning "Could not get Lightsail IP"
        return $null
    }
}

# Display deployment summary
function Show-Summary {
    Log-Success "Deployment completed successfully!"
    Write-Host ""
    Write-Host "==================================" -ForegroundColor Cyan
    Write-Host "DEPLOYMENT SUMMARY FOR PCABDAS.BIZ" -ForegroundColor Cyan
    Write-Host "==================================" -ForegroundColor Cyan
    Write-Host "Domain: $DOMAIN_NAME" -ForegroundColor White
    Write-Host "AWS Region: $AWS_REGION" -ForegroundColor White
    Write-Host "AWS Account: $AWS_ACCOUNT_ID" -ForegroundColor White
    Write-Host "S3 Bucket: $S3_BUCKET" -ForegroundColor White
    Write-Host ""
    
    $lightsailIp = Get-Lightsail-IP
    if ($lightsailIp) {
        Write-Host "Lightsail IP: $lightsailIp" -ForegroundColor White
        Write-Host ""
        Write-Host "Next Steps:" -ForegroundColor Green
        Write-Host "1. Wait 5-10 minutes for the instance to fully start"
        Write-Host "2. SSH to the instance: ssh -i ~/.ssh/lightsail-key.pem ubuntu@$lightsailIp"
        Write-Host "3. Install Docker and deploy your application manually"
        Write-Host "4. Update your domain DNS to point to: $lightsailIp"
        Write-Host ""
        Write-Host "Manual deployment commands:" -ForegroundColor Yellow
        Write-Host "1. Download SSH key: aws lightsail download-default-key-pair --output text --query 'privateKeyBase64' | Out-File -Encoding ASCII lightsail-key.pem"
        Write-Host "2. Connect: ssh -i lightsail-key.pem ubuntu@$lightsailIp"
        Write-Host "3. Install Docker: curl -fsSL https://get.docker.com -o get-docker.sh && sudo sh get-docker.sh"
        Write-Host "4. Login to ECR: aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com"
        Write-Host "5. Run containers: docker run -d -p 80:3000 --name frontend $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/${PROJECT_NAME}-frontend:latest"
        Write-Host "6. Run backend: docker run -d -p 8080:8080 --name backend $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/${PROJECT_NAME}-backend:latest"
    }
    
    Write-Host ""
    Write-Host "Your NFT Marketplace will be available at: http://$lightsailIp" -ForegroundColor Green
}

# Main execution
function Main {
    Log-Info "Starting simplified NFT Marketplace deployment for pcabdas.biz..."
    
    Check-AwsConfig
    Create-ECR-Repositories
    Build-AndPushImages
    Create-Lightsail-Instance
    Show-Summary
}

# Execute main function
Main
