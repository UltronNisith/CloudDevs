# UBI Minimal + Python: install with microdnf, the small package manager.
# Note: there is no dnf in this image.
FROM registry.access.redhat.com/ubi9/ubi-minimal:latest

# Install Python 3.11, then clean the package lists in the same step.
RUN microdnf install -y python3.11 && microdnf clean all

WORKDIR /app
COPY app.py .

EXPOSE 8000

USER 1001

CMD ["python3.11", "app.py"]
