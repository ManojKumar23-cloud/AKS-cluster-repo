# Azure AKS deployment with Terraform

This lab provisions an Azure Resource Group, VNet/subnet, ACR and AKS.
It then builds a small Nginx website, pushes the image to ACR and deploys
two replicas to AKS behind an Azure Load Balancer.

## Prerequisites

- Azure subscription with permission to create resources.
- Azure CLI, Terraform >= 1.6, Docker Desktop and kubectl.
- Permission to create Azure resources and role assignments.
- Sufficient regional VM quota for the selected AKS node VM size.

## 1. Authenticate

Run in PowerShell:

```powershell
az login
az account list --output table
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

Register providers if required:

```powershell
az provider register --namespace Microsoft.ContainerService
az provider register --namespace Microsoft.ContainerRegistry
az provider register --namespace Microsoft.Network
az provider register --namespace Microsoft.Compute
az provider register --namespace Microsoft.ManagedIdentity
```

## 2. Configure Terraform

```powershell
cd terraform
Copy-Item terraform.tfvars.example terraform.tfvars
notepad terraform.tfvars
```

Replace `YOUR_AZURE_SUBSCRIPTION_ID` with the subscription ID.

```powershell
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out main.tfplan
terraform apply main.tfplan
terraform output
```

Keep `terraform.tfstate` and plan files private. Do not commit them to Git.

## 3. Connect kubectl to AKS

From the project root:

```powershell
az aks get-credentials --resource-group rg-aks-terraform --name aks-terraform-demo
kubectl get nodes
kubectl get pods -n kube-system
```

Both worker nodes should become `Ready`.

## 4. Build and push the application image

From the project root:

```powershell
cd application
docker build -t aks-demo-app:v1 .
$acrName = (terraform -chdir=..\terraform output -raw acr_name).Trim()
$acrServer = (terraform -chdir=..\terraform output -raw acr_login_server).Trim()
az acr login --name $acrName
docker tag aks-demo-app:v1 "$acrServer/aks-demo-app:v1"
docker push "$acrServer/aks-demo-app:v1"
az acr repository list --name $acrName --output table
```

The AKS kubelet identity receives the `AcrPull` role from Terraform.
Allow time for Azure RBAC propagation if the first image pull fails.

You can test the image locally before pushing:

```powershell
docker run --rm -d -p 8080:80 --name aks-demo-local aks-demo-app:v1
# Open http://localhost:8080
docker stop aks-demo-local
```

## 5. Set the ACR image in the Kubernetes manifest

From the project root:

```powershell
$acrServer = (terraform -chdir=terraform output -raw acr_login_server).Trim()
(Get-Content .\kubernetes\deployment.yaml -Raw).Replace("ACR_LOGIN_SERVER", $acrServer) |
  Set-Content .\kubernetes\deployment.yaml
```

This replaces the placeholder in the deployment manifest with the actual ACR login server.

## 6. Deploy to AKS

```powershell
kubectl apply -f .\kubernetes\deployment.yaml
kubectl apply -f .\kubernetes\service.yaml

kubectl rollout status deployment/nginx-app
kubectl get deployments
kubectl get pods -o wide
kubectl get service nginx-service --watch
```

Wait until `EXTERNAL-IP` is populated, then open `http://<EXTERNAL-IP>` in a browser.

## 7. Test scaling and self-healing

```powershell
kubectl scale deployment nginx-app --replicas=4
kubectl get pods
kubectl describe deployment nginx-app
kubectl logs deployment/nginx-app
```

Delete one pod to observe the Deployment recreate it:

```powershell
kubectl get pods
kubectl delete pod <POD_NAME>
kubectl get pods --watch
```

## 8. Cleanup

Delete the Kubernetes Service first so its Azure Load Balancer/public IP can be released:

```powershell
kubectl delete -f .\kubernetes\service.yaml
kubectl delete -f .\kubernetes\deployment.yaml
```

Then destroy the Terraform-managed infrastructure:

```powershell
terraform -chdir=terraform plan -destroy
terraform -chdir=terraform destroy
```

Check the Azure Portal afterwards for any remaining resources. Azure billing can continue until all billable resources are removed.

## Notes

- `Standard_D2s_v5` availability and quota vary by region and subscription. If AKS creation fails, check quota and choose a supported VM size.
- AKS provisioning and public IP assignment can take several minutes.
- The AKS `Free` tier does not mean worker nodes, disks, networking or public IPs are free.
- This is a learning setup, not a production-ready architecture.
- The sample service is public HTTP on port 80. Do not use this exposure pattern for sensitive production applications.
- The Terraform state is stored locally by default. For team/production use, configure a secured remote backend with locking and access controls.
