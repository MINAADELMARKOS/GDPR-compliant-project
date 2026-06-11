#!/bin/bash
set -euo pipefail

# Example deployment script
PROJECT_ID=${1:-$(gcloud config get-value project)}
REGION=${2:-europe-west1}

echo "Deploying GDPR data pipeline to project: $PROJECT_ID in region: $REGION"

# Initialize and apply Terraform
terraform init
terraform apply -auto-approve -var="project_id=$PROJECT_ID" -var="region=$REGION"

echo "Terraform deployment complete.  Build and push Docker image."

# Build Docker image
IMAGE=gcr.io/$PROJECT_ID/ingestion-service:latest
docker build -t $IMAGE .
docker push $IMAGE

echo "Deployment completed.  Create Kubernetes manifests and apply them as needed."