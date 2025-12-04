# Azure Function Deployment Script
# This script deploys the Azure Function to Azure

param(
    [string]$ResourceGroupName = "fastmcp-starter-rg",
    [string]$Location = "eastus",
    [string]$StorageAccountName = "fastmcp$(Get-Random -Minimum 10000 -Maximum 99999)",
    [string]$FunctionAppName = "fastmcp-$(Get-Random -Minimum 10000 -Maximum 99999)",
    [string]$PythonVersion = "3.11"
)

# Ensure storage account name is lowercase and valid (3-24 chars, alphanumeric only)
$StorageAccountName = $StorageAccountName.ToLower()
if ($StorageAccountName.Length -gt 24) {
    $StorageAccountName = $StorageAccountName.Substring(0, 24)
}
$StorageAccountName = $StorageAccountName -replace '[^a-z0-9]', ''

# Ensure function app name is lowercase and valid
$FunctionAppName = $FunctionAppName.ToLower()
$FunctionAppName = $FunctionAppName -replace '[^a-z0-9-]', ''

Write-Host "Starting Azure Function deployment..." -ForegroundColor Green
Write-Host "Resource Group: $ResourceGroupName" -ForegroundColor Cyan
Write-Host "Location: $Location" -ForegroundColor Cyan
Write-Host "Storage Account: $StorageAccountName" -ForegroundColor Cyan
Write-Host "Function App: $FunctionAppName" -ForegroundColor Cyan

# Check if resource group exists, create if not
Write-Host "`nChecking resource group..." -ForegroundColor Yellow
$rg = az group show --name $ResourceGroupName --query "name" -o tsv 2>$null
if (-not $rg) {
    Write-Host "Creating resource group: $ResourceGroupName" -ForegroundColor Yellow
    az group create --name $ResourceGroupName --location $Location
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Failed to create resource group" -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "Resource group already exists" -ForegroundColor Green
}

# Create storage account
Write-Host "`nCreating storage account..." -ForegroundColor Yellow
$storage = az storage account show --name $StorageAccountName --resource-group $ResourceGroupName --query "name" -o tsv 2>$null
if (-not $storage) {
    Write-Host "Creating storage account: $StorageAccountName" -ForegroundColor Yellow
    az storage account create `
        --name $StorageAccountName `
        --resource-group $ResourceGroupName `
        --location $Location `
        --sku Standard_LRS
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Failed to create storage account" -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "Storage account already exists" -ForegroundColor Green
}

# Create function app
Write-Host "`nCreating function app..." -ForegroundColor Yellow
$functionApp = az functionapp show --name $FunctionAppName --resource-group $ResourceGroupName --query "name" -o tsv 2>$null
if (-not $functionApp) {
    Write-Host "Creating function app: $FunctionAppName" -ForegroundColor Yellow
    
    # Get storage account connection string
    $storageConnectionString = az storage account show-connection-string `
        --name $StorageAccountName `
        --resource-group $ResourceGroupName `
        --query "connectionString" -o tsv
    
    # Create function app
    az functionapp create `
        --resource-group $ResourceGroupName `
        --consumption-plan-location $Location `
        --runtime python `
        --runtime-version $PythonVersion `
        --functions-version 4 `
        --name $FunctionAppName `
        --storage-account $StorageAccountName `
        --os-type Linux
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Failed to create function app" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "Function app created successfully" -ForegroundColor Green
} else {
    Write-Host "Function app already exists" -ForegroundColor Green
}

# Deploy the function
Write-Host "`nDeploying function code..." -ForegroundColor Yellow
$currentDir = Get-Location
Set-Location $PSScriptRoot

# Create deployment package
Write-Host "Creating deployment package..." -ForegroundColor Yellow

# Install dependencies if requirements.txt exists
if (Test-Path "requirements.txt") {
    Write-Host "Installing dependencies..." -ForegroundColor Yellow
    # Use pip to install dependencies to a local folder for deployment
    $deployFolder = "deploy_package"
    if (Test-Path $deployFolder) {
        Remove-Item -Path $deployFolder -Recurse -Force
    }
    New-Item -ItemType Directory -Path $deployFolder | Out-Null
    
    # Copy function files
    Copy-Item "function_app.py" -Destination $deployFolder
    Copy-Item "host.json" -Destination $deployFolder
    
    # Install dependencies to the deploy folder
    pip install -r requirements.txt -t $deployFolder --no-deps 2>&1 | Out-Null
    pip install azure-functions -t $deployFolder 2>&1 | Out-Null
    
    # Create zip file
    $zipFile = "deploy.zip"
    if (Test-Path $zipFile) {
        Remove-Item $zipFile -Force
    }
    
    Write-Host "Creating zip package..." -ForegroundColor Yellow
    Compress-Archive -Path "$deployFolder\*" -DestinationPath $zipFile -Force
    
    # Deploy using zip deploy
    Write-Host "Uploading deployment package..." -ForegroundColor Yellow
    az functionapp deployment source config-zip `
        --resource-group $ResourceGroupName `
        --name $FunctionAppName `
        --src $zipFile
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "`nDeployment successful!" -ForegroundColor Green
        Write-Host "Function App URL: https://$FunctionAppName.azurewebsites.net" -ForegroundColor Cyan
        Write-Host "Function Endpoint: https://$FunctionAppName.azurewebsites.net/api/HttpExample" -ForegroundColor Cyan
    } else {
        Write-Host "Deployment failed" -ForegroundColor Red
        exit 1
    }
    
    # Cleanup
    Remove-Item -Path $deployFolder -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item $zipFile -Force -ErrorAction SilentlyContinue
} else {
    Write-Host "requirements.txt not found" -ForegroundColor Red
    exit 1
}

Set-Location $currentDir

Write-Host "`nDeployment completed!" -ForegroundColor Green
Write-Host "`nTo test your function, visit:" -ForegroundColor Yellow
Write-Host "https://$FunctionAppName.azurewebsites.net/api/HttpExample?name=Azure" -ForegroundColor Cyan

