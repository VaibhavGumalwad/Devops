FROM python:3.9-slim

WORKDIR /app

COPY webapp/requirements.txt .
RUN pip3 install --no-cache-dir -r requirements.txt

COPY webapp/app.py .

EXPOSE 5000

CMD ["python3", "app.py"]
