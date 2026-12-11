FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PYTHONPATH=/app \
    HOME=/home/user \
    YOLO_CONFIG_DIR=/tmp/Ultralytics \
    PORT=7860

WORKDIR /app

# Runtime libraries needed by OpenCV / PyTorch / ReportLab
RUN apt-get update && apt-get install -y --no-install-recommends \
    libglib2.0-0 \
    libgomp1 \
    libgl1 \
    && rm -rf /var/lib/apt/lists/*

COPY backend/requirements.txt /app/backend/requirements.txt

# Install CPU-only PyTorch first so pip does not pull large CUDA wheels
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir torch torchvision --index-url https://download.pytorch.org/whl/cpu && \
    pip install --no-cache-dir -r /app/backend/requirements.txt && \
    pip uninstall -y opencv-python && \
    pip install --no-cache-dir opencv-python-headless

COPY backend /app/backend

# Hugging Face Spaces runs Docker containers as non-root UID 1000
RUN useradd -m -u 1000 user && \
    mkdir -p /app/backend/data/analyses /tmp/Ultralytics && \
    chown -R user:user /app/backend/data /tmp/Ultralytics

USER user

EXPOSE 7860

CMD ["sh", "-c", "uvicorn backend.app.main:app --host 0.0.0.0 --port ${PORT:-7860} --workers 1"]

