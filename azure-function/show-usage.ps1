# Show Azure Function Usage Information
# This script displays information about the allocated instance and usage metrics

$FunctionAppName = "fastmcp-75737"
$ResourceGroupName = "fastmcp-starter-rg"

Write-Host "`n=== Azure Function Instance Information ===" -ForegroundColor Cyan
Write-Host ""

# Get function app details
$functionApp = az functionapp show --name $FunctionAppName --resource-group $ResourceGroupName --output json | ConvertFrom-Json

Write-Host "Function App Name: " -NoNewline -ForegroundColor Yellow
Write-Host $functionApp.name -ForegroundColor White

Write-Host "SKU/Plan Type: " -NoNewline -ForegroundColor Yellow
Write-Host $functionApp.sku -ForegroundColor White
Write-Host "  → Consumption Plan (Dynamic)" -ForegroundColor Gray
Write-Host "  → Instances are allocated automatically based on demand" -ForegroundColor Gray
Write-Host "  → No fixed instance allocation - scales from 0 to many instances" -ForegroundColor Gray

Write-Host "`nState: " -NoNewline -ForegroundColor Yellow
Write-Host $functionApp.state -ForegroundColor White

Write-Host "Location: " -NoNewline -ForegroundColor Yellow
Write-Host $functionApp.location -ForegroundColor White

Write-Host "URL: " -NoNewline -ForegroundColor Yellow
Write-Host "https://$($functionApp.defaultHostName)" -ForegroundColor Cyan

# Get current metrics (last hour)
Write-Host "`n=== Current Usage Metrics (Last Hour) ===" -ForegroundColor Cyan
Write-Host ""

$resourceId = "/subscriptions/2420b7e8-666c-4dbc-85b0-7831c7e55201/resourceGroups/$ResourceGroupName/providers/Microsoft.Web/sites/$FunctionAppName"

# Get Function Execution Count
Write-Host "Fetching execution metrics..." -ForegroundColor Yellow
$executionCount = az monitor metrics list `
    --resource $resourceId `
    --metric FunctionExecutionCount `
    --start-time (Get-Date).AddHours(-1).ToString("yyyy-MM-ddTHH:mm:ssZ") `
    --end-time (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssZ") `
    --output json | ConvertFrom-Json

if ($executionCount.value -and $executionCount.value[0].timeseries) {
    $totalExecutions = ($executionCount.value[0].timeseries[0].data | Measure-Object -Property total -Sum).Sum
    Write-Host "Function Executions (last hour): " -NoNewline -ForegroundColor Yellow
    Write-Host "$totalExecutions" -ForegroundColor White
} else {
    Write-Host "Function Executions (last hour): " -NoNewline -ForegroundColor Yellow
    Write-Host "0 (no executions yet)" -ForegroundColor Gray
}

# Get Requests
$requests = az monitor metrics list `
    --resource $resourceId `
    --metric Requests `
    --start-time (Get-Date).AddHours(-1).ToString("yyyy-MM-ddTHH:mm:ssZ") `
    --end-time (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssZ") `
    --output json | ConvertFrom-Json

if ($requests.value -and $requests.value[0].timeseries) {
    $totalRequests = ($requests.value[0].timeseries[0].data | Measure-Object -Property total -Sum).Sum
    Write-Host "HTTP Requests (last hour): " -NoNewline -ForegroundColor Yellow
    Write-Host "$totalRequests" -ForegroundColor White
} else {
    Write-Host "HTTP Requests (last hour): " -NoNewline -ForegroundColor Yellow
    Write-Host "0" -ForegroundColor Gray
}

# Get Function Execution Units (billing metric)
$executionUnits = az monitor metrics list `
    --resource $resourceId `
    --metric FunctionExecutionUnits `
    --start-time (Get-Date).AddHours(-1).ToString("yyyy-MM-ddTHH:mm:ssZ") `
    --end-time (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssZ") `
    --output json | ConvertFrom-Json

if ($executionUnits.value -and $executionUnits.value[0].timeseries) {
    $totalUnits = ($executionUnits.value[0].timeseries[0].data | Measure-Object -Property total -Sum).Sum
    Write-Host "Execution Units (last hour): " -NoNewline -ForegroundColor Yellow
    Write-Host "$totalUnits" -ForegroundColor White
    Write-Host "  → Used for billing calculation" -ForegroundColor Gray
} else {
    Write-Host "Execution Units (last hour): " -NoNewline -ForegroundColor Yellow
    Write-Host "0" -ForegroundColor Gray
}

Write-Host "`n=== Where to View Usage in Azure Portal ===" -ForegroundColor Cyan
Write-Host ""

$portalUrl = "https://portal.azure.com/#@anandlizmotors.onmicrosoft.com/resource/subscriptions/2420b7e8-666c-4dbc-85b0-7831c7e55201/resourceGroups/$ResourceGroupName/providers/Microsoft.Web/sites/$FunctionAppName"

Write-Host "1. Function App Overview:" -ForegroundColor Yellow
Write-Host "   $portalUrl" -ForegroundColor Cyan

Write-Host "`n2. Metrics & Monitoring:" -ForegroundColor Yellow
Write-Host "   $portalUrl/metrics" -ForegroundColor Cyan
Write-Host "   → View real-time metrics, execution counts, response times" -ForegroundColor Gray

Write-Host "`n3. Application Insights:" -ForegroundColor Yellow
Write-Host "   https://portal.azure.com/#@anandlizmotors.onmicrosoft.com/resource/subscriptions/2420b7e8-666c-4dbc-85b0-7831c7e55201/resourceGroups/$ResourceGroupName/providers/microsoft.insights/components/$FunctionAppName" -ForegroundColor Cyan
Write-Host "   → Detailed analytics, performance monitoring, logs" -ForegroundColor Gray

Write-Host "`n4. Cost Analysis:" -ForegroundColor Yellow
Write-Host "   https://portal.azure.com/#@anandlizmotors.onmicrosoft.com/resource/subscriptions/2420b7e8-666c-4dbc-85b0-7831c7e55201/resourceGroups/$ResourceGroupName/costanalysis" -ForegroundColor Cyan
Write-Host "   → View costs by resource, usage trends" -ForegroundColor Gray

Write-Host "`n5. Function App → Monitor Section:" -ForegroundColor Yellow
Write-Host "   In the portal, navigate to:" -ForegroundColor Gray
Write-Host "   Function App → Monitor → Metrics" -ForegroundColor Gray
Write-Host "   Function App → Monitor → Logs" -ForegroundColor Gray

Write-Host "`n=== Consumption Plan Details ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Your function is running on a Consumption Plan (Dynamic SKU):" -ForegroundColor White
Write-Host "  • No fixed instance allocation" -ForegroundColor Gray
Write-Host "  • Instances scale automatically from 0 to many based on demand" -ForegroundColor Gray
Write-Host "  • Pay only for execution time and resources consumed" -ForegroundColor Gray
Write-Host "  • Billing is based on:" -ForegroundColor Gray
Write-Host "    - Function Execution Count" -ForegroundColor Gray
Write-Host "    - Function Execution Units (GB-seconds)" -ForegroundColor Gray
Write-Host "    - Data transfer" -ForegroundColor Gray

Write-Host "`n=== Quick Links ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Function Endpoint: " -NoNewline -ForegroundColor Yellow
Write-Host "https://$($functionApp.defaultHostName)/api/HttpExample" -ForegroundColor Cyan

Write-Host "`n"

