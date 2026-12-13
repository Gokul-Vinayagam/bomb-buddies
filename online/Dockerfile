FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt && useradd --system --uid 10001 signal
COPY server.py .
USER signal
ENV SIGNAL_BIND=0.0.0.0 PORT=9080
EXPOSE 9080
CMD ["python", "server.py"]
