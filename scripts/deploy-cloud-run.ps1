# Deploy RealWorld Angular to Google Cloud Run
# Prerequisites: Docker Desktop, gcloud CLI, logged in (`gcloud auth login`)
#
# Usage:
#   .\scripts\deploy-cloud-run.ps1
#   .\scripts\deploy-cloud-run.ps1 -ProjectId "my-gcp-project" -Region "us-central1"

param(
  [string]$ProjectId = "",
  [string]$Region = "us-central1",
  [string]$Service = "realworld-angular",
  [string]$Repo = "cloud-run-source-deploy"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

if (-not $ProjectId) {
  $ProjectId = (gcloud config get-value project 2>$null).Trim()
  if (-not $ProjectId -or $ProjectId -eq "(unset)") {
    Write-Error "No GCP project set. Run: gcloud config set project YOUR_PROJECT_ID"
  }
}

Write-Host "Project : $ProjectId"
Write-Host "Region  : $Region"
Write-Host "Service : $Service"
Write-Host ""

Write-Host "==> Enabling required APIs..."
gcloud services enable `
  run.googleapis.com `
  artifactregistry.googleapis.com `
  cloudbuild.googleapis.com `
  --project $ProjectId

Write-Host "==> Ensuring Artifact Registry repo exists..."
$repoExists = gcloud artifacts repositories describe $Repo `
  --location $Region `
  --project $ProjectId 2>$null
if (-not $repoExists) {
  gcloud artifacts repositories create $Repo `
    --repository-format=docker `
    --location $Region `
    --description="Cloud Run images" `
    --project $ProjectId
}

$Image = "$Region-docker.pkg.dev/$ProjectId/$Repo/${Service}:latest"

Write-Host "==> Configuring Docker auth for Artifact Registry..."
gcloud auth configure-docker "$Region-docker.pkg.dev" --quiet

Write-Host "==> Building image: $Image"
docker build -t $Image .

Write-Host "==> Pushing image..."
docker push $Image

Write-Host "==> Deploying to Cloud Run..."
gcloud run deploy $Service `
  --image $Image `
  --region $Region `
  --platform managed `
  --allow-unauthenticated `
  --port 8080 `
  --memory 512Mi `
  --cpu 1 `
  --min-instances 0 `
  --max-instances 10 `
  --project $ProjectId

$url = gcloud run services describe $Service `
  --region $Region `
  --project $ProjectId `
  --format="value(status.url)"

Write-Host ""
Write-Host "Deployed successfully."
Write-Host "URL: $url"
