# NFT Marketplace Deployment Script for pcabdas.biz (PowerShell)
# Customized for your AWS setup in ap-south-1

param(
    [switch]$Update
)

# Your specific configuration
$DOMAIN_NAME = "pcabdas.biz"
$AWS_REGION = "ap-south-1"
$AWS_ACCOUNT_ID = "314146319737"
$S3_BUCKET = "web3nftmark1"
$DYNAMODB_TABLE_ARN = "arn:aws:dynamodb:ap-south-1:314146319737:table/web3metadata"
$PROJECT_NAME = "nft-marketplace"
$DEPLOYMENT_TYPE = "lightsail"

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
        
        $currentRegion = aws configure get region
        if ($currentRegion -ne $AWS_REGION) {
            Log-Warning "AWS Region mismatch. Expected: $AWS_REGION, Current: $currentRegion"
            Log-Info "Setting region to $AWS_REGION"
            aws configure set region $AWS_REGION
        }
        
        Log-Success "AWS CLI configuration verified"
    }
    catch {
        Log-Error "AWS CLI not configured or credentials invalid"
        Log-Info "Please run: aws configure"
        exit 1
    }
}

# Check if required AWS resources exist
function Check-AwsResources {
    Log-Info "Checking existing AWS resources..."
    
    # Check S3 bucket
    try {
        aws s3 ls "s3://$S3_BUCKET" 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Log-Success "S3 bucket '$S3_BUCKET' exists"
        } else {
            throw "S3 bucket not found"
        }
    }
    catch {
        Log-Error "S3 bucket '$S3_BUCKET' not found"
        Log-Info "Please create the bucket or update the bucket name"
        exit 1
    }
    
    # Check DynamoDB table
    try {
        aws dynamodb describe-table --table-name web3metadata 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Log-Success "DynamoDB table 'web3metadata' exists"
        } else {
            throw "DynamoDB table not found"
        }
    }
    catch {
        Log-Error "DynamoDB table 'web3metadata' not found"
        Log-Info "Please create the table or update the table name"
        exit 1
    }
    
    Log-Success "AWS resources verified"
}

# Deploy infrastructure
function Deploy-Infrastructure {
    Log-Info "Deploying AWS infrastructure..."
    
    Set-Location terraform
    
    # Initialize Terraform
    terraform init
    
    # Plan deployment
    terraform plan -var="domain_name=$DOMAIN_NAME" -var="deployment_type=$DEPLOYMENT_TYPE"
    
    # Apply infrastructure
    $response = Read-Host "This will create AWS resources. Continue? (y/N)"
    if ($response -match "^[yY]([eE][sS])?$") {
        terraform apply -auto-approve -var="domain_name=$DOMAIN_NAME" -var="deployment_type=$DEPLOYMENT_TYPE"
        Log-Success "Infrastructure deployed successfully"
    } else {
        Log-Error "Infrastructure deployment cancelled"
        Set-Location ..
        exit 1
    }
    
    Set-Location ..
}

# Build and push Docker images
function Build-AndPushImages {
    Log-Info "Building and pushing Docker images..."
    
    # Set environment variables for build
    $env:DOMAIN_NAME = $DOMAIN_NAME
    $env:AWS_REGION = $AWS_REGION
    $env:AWS_ACCOUNT_ID = $AWS_ACCOUNT_ID
    
    # Build and push using PowerShell script
    if (Test-Path "build-and-push.ps1") {
        & ".\build-and-push.ps1"
    } else {
        Log-Error "build-and-push.ps1 not found"
        exit 1
    }
    
    # Load image URIs
    if (Test-Path ".env.images") {
        Get-Content ".env.images" | ForEach-Object {
            if ($_ -match "^([^=]+)=(.*)$") {
                Set-Item -Path "env:$($matches[1])" -Value $matches[2]
            }
        }
        $env:FRONTEND_IMAGE = $env:FRONTEND_IMAGE
        $env:BACKEND_IMAGE = $env:BACKEND_IMAGE
        Log-Success "Docker images built and pushed successfully"
    } else {
        Log-Error "Failed to build and push Docker images"
        exit 1
    }
}

# Deploy to Lightsail
function Deploy-Lightsail {
    Log-Info "Deploying to AWS Lightsail..."
    
    # Set environment variables
    $env:DOMAIN_NAME = $DOMAIN_NAME
    $env:FRONTEND_IMAGE = $env:FRONTEND_IMAGE
    $env:BACKEND_IMAGE = $env:BACKEND_IMAGE
    $env:AWS_REGION = $AWS_REGION
    
    # Deploy to Lightsail using bash script
    if (Get-Command "bash" -ErrorAction SilentlyContinue) {
        bash scripts/deploy-lightsail.sh
    } else {
        Log-Error "Bash not available. Please install Git Bash or WSL to run the deployment script."
        exit 1
    }
    
    Log-Success "Lightsail deployment completed"
}

# Verify deployment
function Verify-Deployment {
    Log-Info "Verifying deployment..."
    
    # Wait for DNS propagation
    Log-Info "Waiting for DNS propagation (this may take a few minutes)..."
    Start-Sleep -Seconds 60
    
    # Test endpoints
    Log-Info "Testing endpoints..."
    
    try {
        $frontendResponse = Invoke-WebRequest -Uri "https://$DOMAIN_NAME" -UseBasicParsing -TimeoutSec 10
        if ($frontendResponse.StatusCode -eq 200) {
            Log-Success "Frontend is responding at https://$DOMAIN_NAME"
        } else {
            Log-Warning "Frontend returned status code: $($frontendResponse.StatusCode)"
        }
    }
    catch {
        Log-Warning "Frontend not yet responding, DNS may still be propagating"
    }
    
    try {
        $apiResponse = Invoke-WebRequest -Uri "https://$DOMAIN_NAME/api/health" -UseBasicParsing -TimeoutSec 10
        if ($apiResponse.StatusCode -eq 200) {
            Log-Success "API is responding at https://$DOMAIN_NAME/api/health"
        } else {
            Log-Warning "API returned status code: $($apiResponse.StatusCode)"
        }
    }
    catch {
        Log-Warning "API not yet responding"
    }
}

# Display deployment summary
function Show-Summary {
    Log-Success "Deployment completed successfully!"
    Write-Host ""
    Write-Host "==================================" -ForegroundColor Cyan
    Write-Host "DEPLOYMENT SUMMARY FOR PCABDAS.BIZ" -ForegroundColor Cyan
    Write-Host "==================================" -ForegroundColor Cyan
    Write-Host "Domain: https://$DOMAIN_NAME" -ForegroundColor White
    Write-Host "AWS Region: $AWS_REGION" -ForegroundColor White
    Write-Host "AWS Account: $AWS_ACCOUNT_ID" -ForegroundColor White
    Write-Host "S3 Bucket: $S3_BUCKET" -ForegroundColor White
    Write-Host "DynamoDB Table: web3metadata" -ForegroundColor White
    Write-Host ""
    
    # Get Lightsail IP
    try {
        $lightsailIp = terraform -chdir=terraform output -raw lightsail_static_ip 2>$null
        if ($lightsailIp) {
            Write-Host "Lightsail IP: $lightsailIp" -ForegroundColor White
        } else {
            Write-Host "Lightsail IP: Not available" -ForegroundColor Yellow
        }
    }
    catch {
        Write-Host "Lightsail IP: Not available" -ForegroundColor Yellow
    }
    
    Write-Host ""
    Write-Host "Next Steps:" -ForegroundColor Green
    Write-Host "1. Update your smart contract addresses in frontend/.env.production"
    Write-Host "2. Configure your IPFS metadata URLs"
    Write-Host "3. Test all marketplace functionality"
    Write-Host "4. Monitor your application logs"
    Write-Host ""
    Write-Host "Useful Commands:" -ForegroundColor Green
    Write-Host "- View logs: ssh -i ~/.ssh/lightsail-key.pem ubuntu@<LIGHTSAIL_IP> 'docker-compose logs -f'"
    Write-Host "- Update deployment: .\deploy-pcabdas.ps1 -Update"
    Write-Host "- Destroy infrastructure: terraform -chdir=terraform destroy"
    Write-Host ""
    Write-Host "Your NFT Marketplace is now live at: https://$DOMAIN_NAME" -ForegroundColor Green
}

# Update deployment (skip infrastructure)
function Update-Deployment {
    Log-Info "Updating application deployment..."
    
    Build-AndPushImages
    Deploy-Lightsail
    Verify-Deployment
    
    Log-Success "Application updated successfully!"
}

# Main execution
function Main {
    Log-Info "Starting NFT Marketplace deployment for pcabdas.biz..."
    
    Check-AwsConfig
    Check-AwsResources
    
    if ($Update) {
        Update-Deployment
    } else {
        Deploy-Infrastructure
        Build-AndPushImages
        Deploy-Lightsail
        Verify-Deployment
    }
    
    Show-Summary
}

# Execute main function
Main
