param(
    [Parameter(Mandatory = $true)]
    [string]$SubscriptionId,

    [Parameter(Mandatory = $true)]
    [string]$ResourceGroupName,

    [Parameter(Mandatory = $true)]
    [string]$AksClusterName,

    [Parameter(Mandatory = $true)]
    [string]$AcrName,

    [Parameter(Mandatory = $true)]
    [string]$AcrLoginServer
)

$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path $PSScriptRoot -Parent
$ApplicationPath = Join-Path $ProjectRoot "application"
$KubernetesPath = Join-Path $ProjectRoot "kubernetes"

Write-Host "===================================="
Write-Host "Starting AKS Application Deployment"
Write-Host "===================================="

# Step 1: Select Azure subscription
Write-Host "Selecting Azure subscription..."

az account set --subscription $SubscriptionId

if ($LASTEXITCODE -ne 0) {
    throw "Azure subscription selection failed."
}

# Step 2: Build and push Docker image
Write-Host "Building and pushing Docker image to ACR..."

az acr build `
    --registry $AcrName `
    --image aks-demo-app:v1 `
    $ApplicationPath

if ($LASTEXITCODE -ne 0) {
    throw "Docker image build or ACR push failed."
}

Write-Host "Docker image successfully pushed."

# Step 3: Allow ACR role assignment to propagate
Write-Host "Waiting for ACR permissions to propagate..."

Start-Sleep -Seconds 60

# Step 4: Connect to AKS
Write-Host "Connecting to AKS cluster..."

az aks get-credentials `
    --resource-group $ResourceGroupName `
    --name $AksClusterName `
    --overwrite-existing

if ($LASTEXITCODE -ne 0) {
    throw "Failed to retrieve AKS credentials."
}

# Step 5: Update Kubernetes deployment image
$DeploymentFile = Join-Path $KubernetesPath "deployment.yaml"

$DeploymentContent = Get-Content $DeploymentFile -Raw

$DeploymentContent = $DeploymentContent.Replace(
    "ACR_LOGIN_SERVER",
    $AcrLoginServer
)

$TempDeploymentFile = Join-Path $env:TEMP "aks-deployment.yaml"

Set-Content -Path $TempDeploymentFile -Value $DeploymentContent

# Step 6: Deploy application
Write-Host "Deploying Kubernetes application..."

kubectl apply -f $TempDeploymentFile

if ($LASTEXITCODE -ne 0) {
    throw "Kubernetes deployment failed."
}

# Step 7: Create LoadBalancer service
kubectl apply -f (Join-Path $KubernetesPath "service.yaml")

if ($LASTEXITCODE -ne 0) {
    throw "Kubernetes service creation failed."
}

# Step 8: Wait for application rollout
Write-Host "Waiting for application pods..."

kubectl rollout status deployment/nginx-app --timeout=300s

if ($LASTEXITCODE -ne 0) {
    throw "Application deployment rollout failed."
}

# Step 9: Retrieve public IP
Write-Host "Waiting for LoadBalancer public IP..."

$PublicIP = ""

for ($i = 1; $i -le 30; $i++) {

    $PublicIP = kubectl get service nginx-service `
        -o jsonpath='{.status.loadBalancer.ingress[0].ip}'

    if ($LASTEXITCODE -ne 0) {
        throw "Failed to retrieve Kubernetes service."
    }

    if ($PublicIP) {
        break
    }

    Start-Sleep -Seconds 10
}

Write-Host "===================================="
Write-Host "AKS APPLICATION DEPLOYMENT COMPLETE"
Write-Host "===================================="

kubectl get nodes
kubectl get pods
kubectl get services

if ($PublicIP) {
    Write-Host ""
    Write-Host "Application Public IP: $PublicIP"
    Write-Host "Application URL: http://$PublicIP"
}
else {
    Write-Warning "LoadBalancer IP is still pending. Check kubectl get service nginx-service."
}