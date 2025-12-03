# NFT Marketplace Docker Build and Push Script (PowerShell)
# This script builds and pushes Docker images to AWS ECR

param(
    [string]$FrontendTag = "latest",
    [string]$BackendTag = "latest"
)

# Configuration
$AWS_REGION = "ap-south-1"
$PROJECT_NAME = "nft-marketplace"
$AWS_ACCOUNT_ID = "314146319737"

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

# Check prerequisites
function Check-Prerequisites {
    Log-Info "Checking prerequisites..."
    
    if (!(Get-Command "aws" -ErrorAction SilentlyContinue)) {
        Log-Error "AWS CLI is not installed"
        exit 1
    }
    
    if (!(Get-Command "docker" -ErrorAction SilentlyContinue)) {
        Log-Error "Docker is not installed"
        exit 1
    }
    
    Log-Success "Prerequisites check completed"
}

# Login to AWS ECR
function ECR-Login {
    Log-Info "Logging in to AWS ECR..."
    
    try {
        $loginPassword = aws ecr get-login-password --region $AWS_REGION
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to get ECR login password"
        }
        
        $loginPassword | docker login --username AWS --password-stdin "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
        
        if ($LASTEXITCODE -eq 0) {
            Log-Success "Successfully logged in to ECR"
        } else {
            throw "Failed to login to ECR"
        }
    }
    catch {
        Log-Error "ECR login failed: $_"
        Log-Info "Trying alternative login method..."
        
        # Alternative method using aws ecr get-login
        $loginCommand = aws ecr get-login --no-include-email --region $AWS_REGION
        if ($LASTEXITCODE -eq 0) {
            Invoke-Expression $loginCommand
            if ($LASTEXITCODE -eq 0) {
                Log-Success "Successfully logged in to ECR using alternative method"
            } else {
                Log-Error "Alternative ECR login also failed"
                exit 1
            }
        } else {
            Log-Error "Both ECR login methods failed"
            exit 1
        }
    }
}

# Build and push frontend image
function Build-AndPush-Frontend {
    Log-Info "Building and pushing frontend image..."
    
    # Set environment variables for production build
    $env:VITE_API_URL = "https://pcabdas.biz/api"
    $env:VITE_CONTRACT_ADDRESS = "0xd9145CCE52D386f254917e481eB44e9943F39138"
    $env:VITE_NFT_TOKEN_ADDRESS = "0xd9145CCE52D386f254917e481eB44e9943F39138"
    $env:VITE_CHAIN_ID = "11155111"
    $env:VITE_RPC_URL = "https://sepolia.infura.io/v3/e79f2bfd470b4ee88c5c31285319f25f"
    
    # Build image
    docker build -t "${PROJECT_NAME}-frontend:${FrontendTag}" ./frontend
    if ($LASTEXITCODE -ne 0) {
        Log-Error "Failed to build frontend image"
        exit 1
    }
    
    # Tag for ECR
    docker tag "${PROJECT_NAME}-frontend:${FrontendTag}" "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-frontend:${FrontendTag}"
    
    # Push to ECR
    docker push "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-frontend:${FrontendTag}"
    
    if ($LASTEXITCODE -eq 0) {
        Log-Success "Frontend image pushed successfully"
        $script:FrontendImage = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-frontend:${FrontendTag}"
    } else {
        Log-Error "Failed to push frontend image"
        exit 1
    }
}

# Build and push backend image
function Build-AndPush-Backend {
    Log-Info "Building and pushing backend image..."
    
    # Build image
    docker build -t "${PROJECT_NAME}-backend:${BackendTag}" ./backend
    if ($LASTEXITCODE -ne 0) {
        Log-Error "Failed to build backend image"
        exit 1
    }
    
    # Tag for ECR
    docker tag "${PROJECT_NAME}-backend:${BackendTag}" "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-backend:${BackendTag}"
    
    # Push to ECR
    docker push "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-backend:${BackendTag}"
    
    if ($LASTEXITCODE -eq 0) {
        Log-Success "Backend image pushed successfully"
        $script:BackendImage = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-backend:${BackendTag}"
    } else {
        Log-Error "Failed to push backend image"
        exit 1
    }
}

# Clean up local images
function Cleanup-LocalImages {
    Log-Info "Cleaning up local Docker images..."
    
    try {
        docker rmi "${PROJECT_NAME}-frontend:${FrontendTag}" 2>$null
        docker rmi "${PROJECT_NAME}-backend:${BackendTag}" 2>$null
        docker rmi "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-frontend:${FrontendTag}" 2>$null
        docker rmi "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-backend:${BackendTag}" 2>$null
    }
    catch {
        # Ignore errors during cleanup
    }
    
    Log-Success "Local images cleaned up"
}

# Main execution
function Main {
    Log-Info "Starting NFT Marketplace Docker build and push process..."
    
    Check-Prerequisites
    ECR-Login
    
    # Build and push images
    Build-AndPush-Frontend
    Build-AndPush-Backend
    
    # Save image URIs for deployment
    @"
FRONTEND_IMAGE=$FrontendImage
BACKEND_IMAGE=$BackendImage
"@ | Out-File -FilePath ".env.images" -Encoding UTF8
    
    Cleanup-LocalImages
    
    Log-Success "Build and push completed successfully!"
    Log-Info "Frontend image: $FrontendImage"
    Log-Info "Backend image: $BackendImage"
    Log-Info "Image URIs saved to .env.images"
}

# Execute main function
Main
