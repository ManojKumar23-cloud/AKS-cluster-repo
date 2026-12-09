# Azure AKS Deployment with Terraform

This project demonstrates end-to-end Azure Kubernetes Service (AKS) deployment using Terraform.

It provisions the required Azure infrastructure, including a Resource Group, Virtual Network, Subnet, Azure Container Registry (ACR), and AKS cluster.

It also builds a sample Nginx web application, pushes the Docker image to ACR, and deploys the application to AKS with two replicas behind an Azure Load Balancer.

## Project Architecture

- Azure Resource Group
- Azure Virtual Network and Subnet
- Azure Container Registry (ACR)
- Azure Kubernetes Service (AKS)
- Terraform for Infrastructure as Code
- Docker for Containerization
- Kubernetes for Container Orchestration
- Azure Load Balancer for Application Access
- GitHub for Source Code Management

## Prerequisites

- Azure subscription with permission to create resources.
- Azure CLI.
- Terraform >= 1.6.
- Docker Desktop.
- kubectl.
- Permission to create Azure resources and role assignments.
- Sufficient regional VM quota for the selected AKS node VM size.

## 1. Authenticate with Azure

Run the following commands in PowerShell:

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

Navigate to the Terraform directory:

```powershell
cd terraform
Copy-Item terraform.tfvars.example terraform.tfvars
notepad terraform.tfvars
```

Replace `YOUR_AZURE_SUBSCRIPTION_ID` with your actual Azure subscription ID.

Initialize and validate Terraform:

```powershell
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out main.tfplan
terraform apply main.tfplan
terraform output
```

**Note:** Keep `terraform.tfstate`, `terraform.tfvars`, and plan files private. Do not commit sensitive files to GitHub.

## 3. Connect kubectl to AKS

From the project root:

```powershell
az aks get-credentials --resource-group rg-aks-terraform --name aks-terraform-demo
kubectl get nodes
kubectl get pods -n kube-system
```

Verify that the worker nodes reach the `Ready` state.

## 4. Build and Push the Application Image to ACR

Navigate to the application directory:

```powershell
cd application
docker build -t aks-demo-app:v1 .
```

Retrieve the ACR details:

```powershell
$acrName = (terraform -chdir=..\terraform output -raw acr_name).Trim()
$acrServer = (terraform -chdir=..\terraform output -raw acr_login_server).Trim()
```

Authenticate with Azure Container Registry:

```powershell
az acr login --name $acrName
```

Tag and push the Docker image:

```powershell
docker tag aks-demo-app:v1 "$acrServer/aks-demo-app:v1"
docker push "$acrServer/aks-demo-app:v1"
```

Verify the image:

```powershell
az acr repository list --name $acrName --output table
```

The AKS kubelet identity receives the `AcrPull` role through Terraform. Allow time for Azure RBAC propagation if the initial image pull fails.

### Test the Docker Image Locally

```powershell
docker run --rm -d -p 8080:80 --name aks-demo-local aks-demo-app:v1
```

Open the application:

```text
http://localhost:8080
```

Stop the container:

```powershell
docker stop aks-demo-local
```

## 5. Configure the ACR Image in Kubernetes Manifest

From the project root:

```powershell
$acrServer = (terraform -chdir=terraform output -raw acr_login_server).Trim()

(Get-Content .\kubernetes\deployment.yaml -Raw).Replace("ACR_LOGIN_SERVER", $acrServer) |
  Set-Content .\kubernetes\deployment.yaml
```

This replaces the placeholder with the actual Azure Container Registry login server.

## 6. Deploy the Application to AKS

Deploy the Kubernetes Deployment:

```powershell
kubectl apply -f .\kubernetes\deployment.yaml
```

Deploy the Kubernetes Service:

```powershell
kubectl apply -f .\kubernetes\service.yaml
```

Verify the deployment:

```powershell
kubectl rollout status deployment/nginx-app
kubectl get deployments
kubectl get pods -o wide
kubectl get service nginx-service --watch
```

Wait until the external IP address is assigned.

Access the application using:

```text
http://<EXTERNAL-IP>
```

## 7. Test Kubernetes Scaling and Self-Healing

Scale the application to four replicas:

```powershell
kubectl scale deployment nginx-app --replicas=4
kubectl get pods
kubectl describe deployment nginx-app
kubectl logs deployment/nginx-app
```

### Test Self-Healing

List the running pods:

```powershell
kubectl get pods
```

Delete one pod:

```powershell
kubectl delete pod <POD_NAME>
```

Monitor the pods:

```powershell
kubectl get pods --watch
```

Kubernetes automatically creates a replacement pod to maintain the desired replica count.

## 8. Cleanup – Destroy Azure Infrastructure

Delete the Kubernetes Service first so its Azure Load Balancer and public IP can be released:

```powershell
kubectl delete -f .\kubernetes\service.yaml
kubectl delete -f .\kubernetes\deployment.yaml
```

Navigate to the project root and destroy the Terraform-managed infrastructure:

```powershell
terraform -chdir=terraform plan -destroy
terraform -chdir=terraform destroy
```

Confirm that all resources have been removed from the Azure Portal.

Azure billing can continue until all billable resources are deleted.

## 9. Important Notes

- `Standard_D2s_v5` availability and quota vary by region and subscription. Check regional availability before deployment.
- AKS provisioning and public IP assignment can take several minutes.
- The AKS Free tier does not mean worker nodes, disks, networking, or public IPs are free.
- This project is intended for learning and demonstration purposes, not production deployment.
- The sample application uses public HTTP on port 80. Do not use this exposure pattern for sensitive production applications.
- Terraform state is stored locally by default. For team or production environments, configure a secured remote backend with locking and access controls.
- Never commit Azure credentials, secrets, Terraform state files, or sensitive configuration files to GitHub.

## Technologies Used

| Technology | Purpose |
|---|---|
| Microsoft Azure | Cloud Infrastructure |
| Azure AKS | Kubernetes Cluster |
| Azure ACR | Container Image Registry |
| Terraform | Infrastructure as Code |
| Docker | Containerization |
| Kubernetes | Container Orchestration |
| Azure Load Balancer | Application Traffic Distribution |
| PowerShell | Command Execution |
| Git & GitHub | Version Control |

## Project Objective

The objective of this project is to demonstrate practical knowledge of Azure cloud infrastructure provisioning, Terraform automation, Docker image management, Kubernetes application deployment, scaling, self-healing, and end-to-end AKS operations.