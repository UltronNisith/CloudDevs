# UBI Standard + Python: install with dnf, the full package manager.
FROM registry.access.redhat.com/ubi9/ubi:latest

# Install Python, then clean the package lists in the same step.
RUN dnf install -y python3 && dnf clean all

WORKDIR /app
COPY app.py .

EXPOSE 8000

# Don't run as root unless you have a reason to.
USER 1001

CMD ["python3", "app.py"]
