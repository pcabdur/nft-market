# Get Lightsail instance information

Write-Host "=== Lightsail Instance Information ===" -ForegroundColor Green
Write-Host ""

try {
    # Get all instances
    Write-Host "Getting all instances..." -ForegroundColor Blue
    $instances = aws lightsail get-instances --region ap-south-1 --output json | ConvertFrom-Json
    
    Write-Host "Found $($instances.instances.Count) instances:" -ForegroundColor Yellow
    Write-Host ""
    
    foreach ($instance in $instances.instances) {
        Write-Host "Instance Name: $($instance.name)" -ForegroundColor Cyan
        Write-Host "State: $($instance.state.name)" -ForegroundColor Yellow
        Write-Host "Public IP: $($instance.publicIpAddress)" -ForegroundColor Green
        Write-Host "Private IP: $($instance.privateIpAddress)" -ForegroundColor Gray
        Write-Host "Blueprint: $($instance.blueprintId)" -ForegroundColor Gray
        Write-Host "Bundle: $($instance.bundleId)" -ForegroundColor Gray
        Write-Host "Created: $($instance.createdAt)" -ForegroundColor Gray
        Write-Host "----------------------------------------" -ForegroundColor DarkGray
        Write-Host ""
    }
    
    # Look for our specific instance
    $nftInstance = $instances.instances | Where-Object { $_.name -eq "nft-marketplace-instance" }
    
    if ($nftInstance) {
        Write-Host "=== NFT Marketplace Instance Found ===" -ForegroundColor Green
        Write-Host "Name: $($nftInstance.name)" -ForegroundColor White
        Write-Host "State: $($nftInstance.state.name)" -ForegroundColor Yellow
        Write-Host "Public IP: $($nftInstance.publicIpAddress)" -ForegroundColor Green
        Write-Host ""
        
        if ($nftInstance.state.name -eq "running") {
            Write-Host "✅ Instance is running and ready for deployment!" -ForegroundColor Green
            Write-Host ""
            Write-Host "Next steps:" -ForegroundColor Cyan
            Write-Host "1. Download SSH key:" -ForegroundColor White
            Write-Host "   aws lightsail download-default-key-pair --output text --query 'privateKeyBase64' | Out-File -Encoding ASCII lightsail-key.pem" -ForegroundColor Gray
            Write-Host ""
            Write-Host "2. SSH to instance:" -ForegroundColor White
            Write-Host "   ssh -i lightsail-key.pem ubuntu@$($nftInstance.publicIpAddress)" -ForegroundColor Gray
            Write-Host ""
            Write-Host "3. Your application will be available at:" -ForegroundColor White
            Write-Host "   http://$($nftInstance.publicIpAddress)" -ForegroundColor Green
        } else {
            Write-Host "⚠️ Instance is not running yet. Current state: $($nftInstance.state.name)" -ForegroundColor Yellow
            Write-Host "Please wait a few more minutes and try again." -ForegroundColor Yellow
        }
    } else {
        Write-Host "❌ NFT Marketplace instance not found!" -ForegroundColor Red
        Write-Host "Available instances:" -ForegroundColor Yellow
        foreach ($instance in $instances.instances) {
            Write-Host "- $($instance.name)" -ForegroundColor Gray
        }
    }
    
} catch {
    Write-Host "❌ Error getting instance information: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Troubleshooting steps:" -ForegroundColor Yellow
    Write-Host "1. Check if AWS CLI is configured: aws sts get-caller-identity" -ForegroundColor White
    Write-Host "2. Check if you have permissions for Lightsail" -ForegroundColor White
    Write-Host "3. Verify the region is correct: ap-south-1" -ForegroundColor White
}

Write-Host ""
Write-Host "=== End of Information ===" -ForegroundColor Green
