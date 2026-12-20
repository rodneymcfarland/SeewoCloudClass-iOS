FROM python:3.12-slim
WORKDIR /app
COPY server.py .
ENV PORT=8080 DB_PATH=/data/cloudclass.db
VOLUME ["/data"]
EXPOSE 8080
CMD ["python3", "server.py"]
