# Henery the Hire Tracker - Production Dockerfile
FROM python:3.12-slim

# Set working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements first (for Docker layer caching)
COPY requirements-local.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements-local.txt

# Copy application code
COPY local_app.py .
COPY config_loader.py .

# Create directories for runtime data
RUN mkdir -p /app/resumes /app/data

# Set environment variables
ENV PYTHONUNBUFFERED=1
ENV FLASK_APP=local_app.py
ENV DATABASE_PATH=/app/data/jobs.db

# Expose Flask port
EXPOSE 5000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/api/jobs')" || exit 1

# Run the application
CMD ["python", "local_app.py"]
