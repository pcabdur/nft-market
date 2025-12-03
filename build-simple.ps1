# Simple Docker Build and Push Script for Windows

param(
    [string]$FrontendTag = "latest",
    [string]$BackendTag = "latest"
)

# Configuration
$AWS_REGION = "ap-south-1"
$PROJECT_NAME = "nft-marketplace"
$AWS_ACCOUNT_ID = "314146319737"

Write-Host "[INFO] Starting Docker build and push..." -ForegroundColor Blue

# Login to ECR
Write-Host "[INFO] Logging in to ECR..." -ForegroundColor Blue
$password = aws ecr get-login-password --region $AWS_REGION
$password | docker login --username AWS --password-stdin "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

if ($LASTEXITCODE -eq 0) {
    Write-Host "[SUCCESS] ECR login successful" -ForegroundColor Green
} else {
    Write-Host "[ERROR] ECR login failed" -ForegroundColor Red
    exit 1
}

# Build frontend
Write-Host "[INFO] Building frontend image..." -ForegroundColor Blue
$env:VITE_API_URL = "https://pcabdas.biz/api"
$env:VITE_CONTRACT_ADDRESS = "0xd9145CCE52D386f254917e481eB44e9943F39138"
$env:VITE_NFT_TOKEN_ADDRESS = "0xd9145CCE52D386f254917e481eB44e9943F39138"
$env:VITE_CHAIN_ID = "11155111"
$env:VITE_RPC_URL = "https://sepolia.infura.io/v3/e79f2bfd470b4ee88c5c31285319f25f"

docker build -t "${PROJECT_NAME}-frontend:${FrontendTag}" ./frontend
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Frontend build failed" -ForegroundColor Red
    exit 1
}

# Tag and push frontend
docker tag "${PROJECT_NAME}-frontend:${FrontendTag}" "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-frontend:${FrontendTag}"
docker push "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-frontend:${FrontendTag}"

if ($LASTEXITCODE -eq 0) {
    Write-Host "[SUCCESS] Frontend image pushed" -ForegroundColor Green
    $FrontendImage = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-frontend:${FrontendTag}"
} else {
    Write-Host "[ERROR] Frontend push failed" -ForegroundColor Red
    exit 1
}

# Build backend
Write-Host "[INFO] Building backend image..." -ForegroundColor Blue
docker build -t "${PROJECT_NAME}-backend:${BackendTag}" ./backend
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Backend build failed" -ForegroundColor Red
    exit 1
}

# Tag and push backend
docker tag "${PROJECT_NAME}-backend:${BackendTag}" "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-backend:${BackendTag}"
docker push "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-backend:${BackendTag}"

if ($LASTEXITCODE -eq 0) {
    Write-Host "[SUCCESS] Backend image pushed" -ForegroundColor Green
    $BackendImage = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${PROJECT_NAME}-backend:${BackendTag}"
} else {
    Write-Host "[ERROR] Backend push failed" -ForegroundColor Red
    exit 1
}

# Save image URIs
"FRONTEND_IMAGE=$FrontendImage" | Out-File -FilePath ".env.images" -Encoding UTF8
"BACKEND_IMAGE=$BackendImage" | Add-Content -Path ".env.images" -Encoding UTF8

Write-Host "[SUCCESS] Build and push completed!" -ForegroundColor Green
Write-Host "[INFO] Frontend: $FrontendImage" -ForegroundColor Cyan
Write-Host "[INFO] Backend: $BackendImage" -ForegroundColor Cyan
