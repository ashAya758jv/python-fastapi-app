FROM python:3.13-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /code
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app
# OpenShift assigns a namespace-specific UID; the application needs only read access.
RUN adduser --disabled-password --gecos "" --uid 10001 appuser && \
    chgrp -R 0 /code && chmod -R g=u /code
USER 10001
EXPOSE 8000
CMD ["uvicorn", "app.mainn:app", "--host", "0.0.0.0", "--port", "8000"]
