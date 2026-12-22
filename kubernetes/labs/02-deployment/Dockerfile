# Start from a small ready-made Python image.
FROM python:3.12-slim

# Work inside /app in the container.
WORKDIR /app

# Copy just our app file in.
COPY app.py .

# Note: this app listens on port 8000.
EXPOSE 8000

# When the container starts, run the app.
CMD ["python", "app.py"]
