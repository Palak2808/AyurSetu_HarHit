# FROM python:3.11-slim

# # OCR for scanned Samhita PDFs (Hindi + Sanskrit models) and PDF rasterising
# RUN apt-get update && apt-get install -y --no-install-recommends \
#         tesseract-ocr tesseract-ocr-hin tesseract-ocr-san poppler-utils \
#     && rm -rf /var/lib/apt/lists/*

# WORKDIR /app
# COPY requirements*.txt ./
# ARG WITH_VECTORS=false
# RUN pip install --no-cache-dir -r requirements.txt \
#     && if [ "$WITH_VECTORS" = "true" ]; then pip install --no-cache-dir -r requirements-vector.txt; fi

# COPY . .
# RUN python -m ingest.build_index --no-vectors

# ENV AYUR_LLM_BACKEND=extractive PYTHONUNBUFFERED=1
# EXPOSE 8000
# CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
FROM python:3.11-slim

# OCR for scanned Samhita PDFs (Hindi + Sanskrit models) and PDF rasterizing
RUN apt-get update && apt-get install -y --no-install-recommends \
    tesseract-ocr tesseract-ocr-hin tesseract-ocr-san poppler-utils \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements*.txt ./

ARG WITH_VECTORS=false
RUN pip install --no-cache-dir -r requirements.txt \
    && if [ "$WITH_VECTORS" = "true" ]; then pip install --no-cache-dir -r requirements-vector.txt; fi

COPY . .

# Build the database and search index into the image
RUN python -m ingest.build_index --no-vectors
RUN AYUR_USE_VECTORS=off python -c "from app.retrieval.hybrid import Retriever; Retriever().load()"

ENV AYUR_LLM_BACKEND=extractive \
    AYUR_USE_VECTORS=off \
    PYTHONUNBUFFERED=1

EXPOSE 10000

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-10000}"]