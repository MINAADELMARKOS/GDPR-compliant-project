## Architecture Overview

The data ingestion pipeline consists of three layers: ingestion, processing and storage.

1. **Ingestion layer:** Clients publish JSON events containing user interactions to a Pub/Sub topic.  Terraform provisions the topic and a subscription.
2. **Processing layer:** A containerised Python service running in GKE subscribes to the topic, pseudonymises sensitive identifiers and writes structured records to BigQuery.  Raw payloads are optionally archived to Cloud Storage for audit purposes.
3. **Storage layer:** A BigQuery table stores processed events partitioned by ingestion date, enabling efficient querying.  Data retention policies ensure that records are deleted or anonymised after a defined period.

Additional components include a Cloud Storage bucket for landing zone, KMS keys for encryption, IAM roles for least‑privilege access and a Kubernetes deployment manifest (not included) for the ingestion service.