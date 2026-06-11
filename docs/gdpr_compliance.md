## GDPR Compliance Considerations

This project incorporates several design elements to align with the General Data Protection Regulation (GDPR):

* **Data Minimisation & Retention:** The storage bucket applies lifecycle rules to automatically delete objects older than 90 days.  BigQuery tables have default expiration set to one year.  Adjust these values to fit your organisation’s retention policy.
* **Pseudonymisation:** The `pipeline.py` pseudonymises user identifiers using SHA‑256 hashing before persisting to BigQuery.  Real identifiers are never stored in clear text.
* **Encryption:** All data at rest in GCS, Pub/Sub and BigQuery is encrypted.  The storage bucket uses a custom KMS key with automatic rotation.
* **Access Controls:** Terraform provisions service accounts with the minimum IAM roles needed to ingest and query data.  Human access to raw logs is restricted.
* **Right to Erasure:** Because identifiers are pseudonymised, subject removal requests can be honoured by deleting or rehashing hashed IDs.  You could extend the pipeline to maintain a mapping service for salt management.
* **Audit & Monitoring:** Cloud Logging captures all access to GCS, Pub/Sub and BigQuery.  Use Cloud Audit Logs to track who accessed or modified data.  Alerts can be configured on anomalous access patterns.
* **Data Residency:** All resources are deployed in the `europe-west1` region to keep data within the EU.  Adjust the `region` variable to meet specific residency requirements.

This example is not legal advice.  Consult your legal and compliance teams to ensure full GDPR compliance.