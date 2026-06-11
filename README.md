# GDPR-Compliant Data Ingestion Pipeline on GCP

This project demonstrates how to build a scalable, GDPR‑compliant data ingestion pipeline on **Google Cloud Platform (GCP)** using **Terraform** for Infrastructure‑as‑Code, **Docker** containers orchestrated via **Kubernetes (GKE)** and a lightweight **Python** application for streaming ingestion.  It is designed as an end‑to‑end example that can be adapted to meet stringent European data privacy regulations such as the **General Data Protection Regulation (GDPR)**.

## Overview

The sample architecture provisions the following components via Terraform:

* **Google Cloud Storage (GCS)** bucket for raw data ingestion with lifecycle rules to automatically delete or archive records after a configurable retention period.
* **Pub/Sub** topic and subscription for streaming ingestion.
* **BigQuery** dataset and table partitioned by ingestion date for analytical queries.
* **Google Kubernetes Engine (GKE)** cluster to run containerised Python services.
* **Service accounts and IAM roles** with least‑privilege permissions.

Within the GKE cluster, a Python application (see `pipeline.py`) consumes messages from Pub/Sub, applies simple transformation/validation, enforces GDPR requirements like pseudonymisation of personally identifiable information, and writes the results to BigQuery.

## Project Structure

```
.
├── main.tf               # Terraform configuration for GCP resources
├── variables.tf          # Input variables and defaults
├── outputs.tf            # Output values (e.g., bucket names, table IDs)
├── pipeline.py           # Python service to ingest & transform data
├── Dockerfile            # Build instructions for the Python container
├── deploy.sh             # Deployment script using Terraform & kubectl
├── docs/
│   ├── architecture.md   # High‑level architecture & design decisions
│   └── gdpr_compliance.md # How the pipeline addresses GDPR requirements
└── LICENSE
```

## Getting Started

1. **Install prerequisites:** Terraform ≥1.5, Google Cloud SDK, Docker, kubectl.
2. **Configure GCP:** Create a new project and enable IAM, BigQuery, Pub/Sub, Compute Engine APIs. Set up billing.
3. **Clone this repository:**

```bash
git clone https://github.com/youruser/gdpr_data_pipeline.git
cd gdpr_data_pipeline
```

4. **Initialize and apply Terraform:**

```bash
cd terraform
terraform init
terraform apply -var="project_id=<your-gcp-project>" -var="region=europe-west1"
```

5. **Build and push Docker image:**

```bash
docker build -t gcr.io/<your-gcp-project>/ingestion-service:latest .
docker push gcr.io/<your-gcp-project>/ingestion-service:latest
```

6. **Deploy to GKE:**

```bash
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/secret.yaml
```

7. **Send test data:** Use the Pub/Sub console or CLI to publish JSON messages to the topic. Monitor logs and BigQuery table for ingested records.

## Key Features

* **Infrastructure‑as‑Code (IaC):** The entire cloud infrastructure is defined in Terraform, allowing repeatable, version‑controlled deployments.
* **Containerisation:** The ingestion service is packaged in a Docker container and runs on a managed Kubernetes cluster for scalability and fault tolerance.
* **GDPR Focus:** Data is pseudonymised before storage; retention policies and encryption are enforced at rest and in transit. See [`docs/gdpr_compliance.md`](docs/gdpr_compliance.md) for details.
* **Monitoring & Logging:** Cloud Logging and Cloud Monitoring are enabled to track pipeline health and audit access.

## Contribution Guidelines

This repository is intended as a learning resource and demonstration.  Feel free to fork it and adapt it to your organisation’s specific compliance needs.  Contributions should maintain a strong focus on data privacy, security and operational best practices.
