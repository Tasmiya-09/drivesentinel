\# Deployment



This API is containerized and ready to deploy to Google Cloud Run.



\## Build and test locally



docker build -t drivesentinel-api .

docker run -p 3001:3001 -v "$env:APPDATA\\gcloud\\application\_default\_credentials.json:/creds.json" -e GOOGLE\_APPLICATION\_CREDENTIALS=/creds.json drivesentinel-api



\## Deploy to Cloud Run (requires billing enabled on the GCP project)



gcloud run deploy drivesentinel-api --source . --project drivesentinel-511514 --region us-east1 --allow-unauthenticated



This builds the container in the cloud, pushes it to Google's container registry, and deploys it as a public HTTPS endpoint automatically.

