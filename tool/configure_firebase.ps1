param(
    [Parameter(Mandatory = $true)]
    [string]$GoogleServicesPath,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$outputPath = Join-Path $projectRoot 'firebase.env.json'
$sourcePath = (Resolve-Path -LiteralPath $GoogleServicesPath).Path

if ((Test-Path -LiteralPath $outputPath) -and -not $Force) {
    throw "firebase.env.json already exists. Review it first, or rerun with -Force to replace it."
}

$googleServices = Get-Content -LiteralPath $sourcePath -Raw | ConvertFrom-Json
$projectInfo = $googleServices.project_info
if ($null -eq $projectInfo) {
    throw 'The input file is not a valid Firebase google-services.json (missing project_info).'
}

$projectId = [string]$projectInfo.project_id
$senderId = [string]$projectInfo.project_number
if ([string]::IsNullOrWhiteSpace($projectId) -or [string]::IsNullOrWhiteSpace($senderId)) {
    throw 'The Firebase project ID or project number is missing from google-services.json.'
}

$matchingClients = @(
    $googleServices.client | Where-Object {
        $_.client_info.android_client_info.package_name -eq 'com.hatian.hatian'
    }
)
if ($matchingClients.Count -ne 1) {
    throw "Expected one Android app registered as com.hatian.hatian; found $($matchingClients.Count)."
}

$client = $matchingClients[0]
$appId = [string]$client.client_info.mobilesdk_app_id
$apiKey = [string]$client.api_key[0].current_key
if ([string]::IsNullOrWhiteSpace($appId) -or [string]::IsNullOrWhiteSpace($apiKey)) {
    throw 'The Android app ID or API key is missing from google-services.json.'
}

$config = [ordered]@{
    HATIAN_FIREBASE_API_KEY = $apiKey
    HATIAN_FIREBASE_APP_ID = $appId
    HATIAN_FIREBASE_MESSAGING_SENDER_ID = $senderId
    HATIAN_FIREBASE_PROJECT_ID = $projectId
    HATIAN_FIREBASE_AUTH_DOMAIN = "$projectId.firebaseapp.com"
    HATIAN_FIREBASE_STORAGE_BUCKET = [string]$projectInfo.storage_bucket
}

$json = $config | ConvertTo-Json
[System.IO.File]::WriteAllText(
    $outputPath,
    $json + [Environment]::NewLine,
    [System.Text.UTF8Encoding]::new($false)
)

Write-Output "Firebase app configuration written to $outputPath"
Write-Output 'The API key was not printed. Keep firebase.env.json local; it is git-ignored.'
