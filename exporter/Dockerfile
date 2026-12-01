FROM python:3.12-slim

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY pipeline_exporter.py .

# Do not run as root
RUN useradd --system --uid 10001 exporter
USER 10001

EXPOSE 9105
CMD ["python", "pipeline_exporter.py"]
