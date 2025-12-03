# Script to fix ECR permissions for Lightsail instance
# This script attaches the necessary ECR policy to the Lightsail instance role

param(
    [string]$AWSRegion = "us-east-1",
    [string]$RoleName = "AmazonLightsailInstanceRole"
)

# Colors for output
$Red = "`e[31m"
$Green = "`e[32m"
$Yellow = "`e[33m"
$Blue = "`e[34m"
$NC = "`e[0m" # No Color

# Logging functions
function Log-Info {
    param([string]$Message)
    Write-Host "${Blue}[INFO]${NC} $Message"
}

function Log-Success {
    param([string]$Message)
    Write-Host "${Green}[SUCCESS]${NC} $Message"
}

function Log-Warning {
    param([string]$Message)
    Write-Host "${Yellow}[WARNING]${NC} $Message"
}

function Log-Error {
    param([string]$Message)
    Write-Host "${Red}[ERROR]${NC} $Message"
}

Log-Info "Fixing ECR permissions for Lightsail instance role..."

# Create ECR policy document
$ecrPolicy = @{
    Version = "2012-10-17"
    Statement = @(
        @{
            Effect = "Allow"
            Action = @(
                "ecr:GetAuthorizationToken",
                "ecr:BatchCheckLayerAvailability",
                "ecr:GetDownloadUrlForLayer",
                "ecr:BatchGetImage"
            )
            Resource = "*"
        }
    )
} | ConvertTo-Json -Depth 10

# Save policy to temporary file
$policyFile = "ecr-policy.json"
$ecrPolicy | Out-File -FilePath $policyFile -Encoding UTF8

Log-Info "Created ECR policy document"

try {
    # Attach the policy to the Lightsail instance role
    Log-Info "Attaching ECR policy to $RoleName..."
    
    $result = aws iam put-role-policy --role-name $RoleName --policy-name LightsailECRAccess --policy-document file://$policyFile
    
    if ($LASTEXITCODE -eq 0) {
        Log-Success "ECR policy attached successfully to $RoleName"
    } else {
        Log-Error "Failed to attach ECR policy. You may need to run this with appropriate AWS credentials."
        Log-Info "Make sure you have the following permissions:"
        Log-Info "- iam:PutRolePolicy"
        Log-Info "- iam:GetRole"
        exit 1
    }
} catch {
    Log-Error "An error occurred: $_"
    exit 1
} finally {
    # Clean up
    if (Test-Path $policyFile) {
        Remove-Item $policyFile
    }
}

Log-Success "ECR permissions have been fixed!"
Log-Info "You can now run your deployment script again."
