# Same tiny app as Docker Lab 1, but the base image is multi-arch.
# Buildx picks the right python:3.12-slim variant per target platform.
FROM python:3.12-slim

WORKDIR /app
COPY app.py .

EXPOSE 8000

CMD ["python", "app.py"]
