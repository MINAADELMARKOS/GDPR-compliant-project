terraform {
  required_version = ">= 1.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 4.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.11"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

provider "kubernetes" {
  host                   = google_container_cluster.primary.endpoint
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(google_container_cluster.primary.master_auth[0].cluster_ca_certificate)
}

data "google_client_config" "default" {}

# Create a storage bucket for raw data
resource "google_storage_bucket" "raw_data" {
  name     = "${var.project_id}-raw-data-${random_id.bucket_id.hex}"
  location = var.region
  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      age = 90 # delete objects older than 90 days (GDPR data minimisation)
    }
  }
  versioning {
    enabled = true
  }
  encryption {
    default_kms_key_name = google_kms_crypto_key.default.id
  }
}

resource "random_id" "bucket_id" {
  byte_length = 4
}

# KMS key for encryption
resource "google_kms_key_ring" "default" {
  name     = "data-ring"
  location = var.region
}

resource "google_kms_crypto_key" "default" {
  name            = "data-key"
  key_ring        = google_kms_key_ring.default.id
  rotation_period = "2592000s" # 30 days
}

# Pub/Sub topic & subscription
resource "google_pubsub_topic" "ingestion" {
  name = "ingestion-topic"
}

resource "google_pubsub_subscription" "ingestion_sub" {
  name  = "ingestion-sub"
  topic = google_pubsub_topic.ingestion.id
}

# BigQuery dataset
resource "google_bigquery_dataset" "warehouse" {
  dataset_id    = "gdpr_warehouse"
  location      = var.region
  default_table_expiration_ms = 31557600000 # 1 year
  delete_contents_on_destroy   = true
}

resource "google_bigquery_table" "events" {
  dataset_id = google_bigquery_dataset.warehouse.dataset_id
  table_id   = "events"
  schema     = file("${path.module}/schemas/events.json")
  time_partitioning {
    type = "DAY"
    field = "ingestion_date"
  }
}

# Create GKE cluster
resource "google_container_cluster" "primary" {
  name     = "gdpr-cluster"
  location = var.region

  remove_default_node_pool = true
  initial_node_count       = 1

  networking_mode = "VPC_NATIVE"
  ip_allocation_policy {}
}

resource "google_container_node_pool" "primary_nodes" {
  name       = "primary-nodes"
  cluster    = google_container_cluster.primary.name
  location   = var.region
  node_count = 1
  node_config {
    machine_type = "e2-standard-2"
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform",
    ]
  }
  autoscaling {
    min_node_count = 1
    max_node_count = 3
  }
}

output "storage_bucket" {
  value = google_storage_bucket.raw_data.url
}

output "pubsub_topic" {
  value = google_pubsub_topic.ingestion.name
}

output "bigquery_table" {
  value = "${google_bigquery_dataset.warehouse.dataset_id}.${google_bigquery_table.events.table_id}"
}
