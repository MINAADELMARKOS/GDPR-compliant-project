"""
GDPR‑compliant ingestion service.

This service subscribes to a Pub/Sub topic, reads JSON messages representing user
events, pseudonymises personally identifiable information (PII), and writes the
transformed data to a BigQuery table.  It also uploads the raw payloads to
Cloud Storage as a backup.

Note: This script is a simplified example and should be adapted for
production workloads (proper error handling, retries, batching, etc.).
"""

import base64
import json
import os
import hashlib
from datetime import datetime, timezone

from google.cloud import pubsub_v1, bigquery, storage

# Environment variables set via Kubernetes secrets
PROJECT_ID = os.environ.get("GCP_PROJECT")
PUBSUB_SUB = os.environ.get("PUBSUB_SUB")
BQ_DATASET = os.environ.get("BQ_DATASET")
BQ_TABLE = os.environ.get("BQ_TABLE")
GCS_BUCKET = os.environ.get("GCS_BUCKET")


def pseudonymise(value: str) -> str:
    """Simple hash function to pseudonymise user identifiers."""
    return hashlib.sha256(value.encode()).hexdigest()


def process_message(message: pubsub_v1.subscriber.message.Message, bq_client: bigquery.Client, storage_client: storage.Client):
    try:
        data = json.loads(message.data.decode("utf-8"))

        # Pseudonymise PII fields
        user_id = data.get("user_id", "")
        data["user_id"] = pseudonymise(user_id)

        # Add ingestion date for partitioning
        data["ingestion_date"] = datetime.now(timezone.utc).date().isoformat()

        # Write to BigQuery
        table_ref = f"{PROJECT_ID}.{BQ_DATASET}.{BQ_TABLE}"
        bq_client.insert_rows_json(table_ref, [data])

        # Archive raw message to Cloud Storage (optional)
        bucket = storage_client.bucket(GCS_BUCKET)
        blob_name = f"raw/{datetime.now(timezone.utc).strftime('%Y/%m/%d/%H%M%S')}_{message.message_id}.json"
        blob = bucket.blob(blob_name)
        blob.upload_from_string(json.dumps(data))

        message.ack()
        print(f"Processed message {message.message_id}")
    except Exception as e:
        print(f"Error processing message {message.message_id}: {e}")
        message.nack()


def main():
    subscriber = pubsub_v1.SubscriberClient()
    subscription_path = subscriber.subscription_path(PROJECT_ID, PUBSUB_SUB)
    bq_client = bigquery.Client()
    storage_client = storage.Client()

    def callback(message):
        process_message(message, bq_client, storage_client)

    future = subscriber.subscribe(subscription_path, callback=callback)
    print(f"Listening for messages on {subscription_path}...")
    try:
        future.result()
    except KeyboardInterrupt:
        future.cancel()


if __name__ == "__main__":
    main()