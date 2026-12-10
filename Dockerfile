# Docker image of the FastAPI application (scanned by Trivy and attacked by OWASP ZAP in the CI).
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Apply the Debian security updates: the base image is built before some patches
# are published (Trivy found glibc, openssl and zstd CVEs that are already fixed).
RUN apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*

# Only the runtime dependencies go into the image (no pytest / pylint): fewer
# packages means a smaller attack surface and fewer CVEs for Trivy to find.
COPY requirements-prod.txt .
RUN pip install --no-cache-dir -r requirements-prod.txt

COPY main.py .

# Never run the application as root inside the container.
RUN useradd --create-home --uid 10001 appuser
USER appuser

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/')" || exit 1

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
