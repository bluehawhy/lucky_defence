FROM python:3.12-slim
WORKDIR /app
RUN pip install --no-cache-dir fastapi==0.115.14 uvicorn==0.34.3 'psycopg[binary]==3.2.9' email-validator==2.2.0
COPY api/main.py api/verify.html api/email.html web/icons/Icon-192.png ./
USER 65534
CMD ["uvicorn","main:app","--host","0.0.0.0","--port","8000","--no-access-log"]
