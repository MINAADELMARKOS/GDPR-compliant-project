FROM python:3.10-slim

WORKDIR /app

COPY pipeline.py ./

RUN pip install --no-cache-dir google-cloud-pubsub google-cloud-bigquery google-cloud-storage

ENV PYTHONUNBUFFERED=1

CMD ["python", "pipeline.py"]