$TenantId     = $env:TENANT_ID
$ClientId     = $env:CLIENT_ID
$ClientSecret = $env:CLIENT_SECRET
$SlackWebhook = $env:SLACK_WEBHOOK

Write-Host "Starting MFA Watchdog Service..." -ForegroundColor Cyan

# 1. Authenticate
$TokenUrl = "https://login.microsoftonline.com/$TenantId/oauth2/v2.0/token"
$Body = @{
    client_id     = $ClientId
    client_secret = $ClientSecret
    scope         = "https://graph.microsoft.com/.default"
    grant_type    = "client_credentials"
}
$TokenResponse = Invoke-RestMethod -Uri $TokenUrl -Method Post -Body $Body
$AccessToken = $TokenResponse.access_token
$Headers = @{ Authorization = "Bearer $AccessToken" }

# 2. Get All Active Users
$GraphUrl = "https://graph.microsoft.com/v1.0/users?`$select=id,displayName,userPrincipalName,accountEnabled&`$filter=accountEnabled eq true"
$Users = (Invoke-RestMethod -Uri $GraphUrl -Method Get -Headers $Headers).value

# 3. Scan for MFA Violations
$Violators = @()
Write-Host "Scanning $($Users.Count) active users for MFA status..."

foreach ($User in $Users) {
    $MfaUrl = "https://graph.microsoft.com/beta/users/$($User.id)/authentication/requirements"
    try {
        $MfaReq = Invoke-RestMethod -Uri $MfaUrl -Method Get -Headers $Headers
        if (-not $MfaReq.perUserMfaState -or $MfaReq.perUserMfaState -eq "disabled") {
            $Violators += "• $($User.displayName) ($($User.userPrincipalName))"
        }
    } catch {
        Write-Host "Error checking $($User.displayName)." -ForegroundColor Red
    }
}

# 4. Alert Logic
if ($Violators.Count -gt 0) {
    Write-Host "Found unprotected users! Triggering Slack..." -ForegroundColor Yellow
    
    $Message = "🚨 *Security Alert: Active Users Missing MFA* 🚨`n"
    $Message += "The following users do NOT have MFA enabled:`n"
    foreach ($V in $Violators) {
        $Message += "$V`n"
    }
    $Message += "`n_Please enable MFA for these accounts in the Microsoft 365 Admin Center._"

    $SlackPayload = @{ text = $Message } | ConvertTo-Json
    Invoke-RestMethod -Uri $SlackWebhook -Method Post -Body $SlackPayload -ContentType 'application/json'
} else {
    Write-Host "All users are secure. No Slack alert needed." -ForegroundColor Green
}
Write-Host "Watchdog execution finished."
