FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    HOME=/tmp \
    TMPDIR=/tmp \
    PORT=8080 \
    EQUITY_RADAR_DATA_DIR=/var/lib/equity-radar

WORKDIR /app

COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

COPY *.py ./
COPY static ./static

RUN groupadd --gid 1001 appgroup \
    && useradd --uid 1001 --gid 1001 --no-create-home --shell /usr/sbin/nologin appuser \
    && mkdir -p /var/lib/equity-radar/cache \
    && chown -R 1001:1001 /app /var/lib/equity-radar

USER 1001:1001

EXPOSE 8080

CMD ["python", "server.py"]
