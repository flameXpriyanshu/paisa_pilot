# Deploy the API to Google Cloud Run

> **On Windows PowerShell?** The commands below use bash syntax. Use
> [docs/guide/08-deploy-cloud-run.md](../docs/guide/08-deploy-cloud-run.md)
> instead: same steps, PowerShell commands, beginner-friendly.

Cloud Run builds the `Dockerfile` in this folder and runs it. Secrets live in
Secret Manager, never in the image or the repo. Run these commands from the
`server/` folder after installing the [gcloud CLI](https://cloud.google.com/sdk/docs/install).

## 0. One-time project setup

```bash
gcloud auth login
gcloud config set project YOUR_GCP_PROJECT_ID
gcloud config set run/region asia-south1   # Mumbai, closest to users in India

gcloud services enable run.googleapis.com cloudbuild.googleapis.com \
    artifactregistry.googleapis.com secretmanager.googleapis.com
```

**Set a budget alert first:** Cloud console -> Billing -> Budgets & alerts ->
Create budget -> ₹500 per month, alerts at 50%, 90% and 100%. With min
instances at 0 the API costs almost nothing when idle, but the alert protects
you from surprises.

## 1. Store the secrets

```bash
# Supabase "Session pooler" connection string (IPv4; Cloud Run has no IPv6 egress by default)
printf '%s' 'postgresql://postgres.xxxx:PASSWORD@aws-0-ap-south-1.pooler.supabase.com:5432/postgres' \
  | gcloud secrets create paisapilot-database-url --data-file=-

printf '%s' 'sk-ant-...' | gcloud secrets create paisapilot-llm-api-key --data-file=-
```

To change a secret later: `printf '%s' 'NEW' | gcloud secrets versions add paisapilot-llm-api-key --data-file=-`
and redeploy.

Let Cloud Run's service account read them (by default it is the Compute
Engine default service account):

```bash
PROJECT_NUMBER=$(gcloud projects describe $(gcloud config get-value project) --format='value(projectNumber)')
for s in paisapilot-database-url paisapilot-llm-api-key; do
  gcloud secrets add-iam-policy-binding $s \
    --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
    --role="roles/secretmanager.secretAccessor"
done

# Source deploys build as that same account. Projects under the newer
# org security defaults don't give it Editor automatically, so grant the builder role:
gcloud projects add-iam-policy-binding $(gcloud config get-value project) \
  --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
  --role="roles/run.builder" --condition=None
```

## 2. Build and deploy

`--source .` uploads this folder, builds the Dockerfile with Cloud Build,
stores the image in Artifact Registry and deploys it, in one command:

```bash
gcloud run deploy paisapilot-api \
  --source . \
  --allow-unauthenticated \
  --set-secrets DATABASE_URL=paisapilot-database-url:latest,LLM_API_KEY=paisapilot-llm-api-key:latest \
  --set-env-vars FIREBASE_PROJECT_ID=YOUR_FIREBASE_PROJECT_ID,LLM_MODEL=claude-haiku-5-5 \
  --min-instances 0 \
  --max-instances 2 \
  --memory 512Mi \
  --timeout 120 \
  --cpu-boost
```

`--allow-unauthenticated` is correct here: Cloud Run lets requests in, and the
API itself rejects any request without a valid Firebase ID token (except
`/health`).

The command prints the service URL, for example
`https://paisapilot-api-abc123-el.a.run.app`.

## 3. Check it

```bash
curl https://YOUR-SERVICE-URL/health          # {"status":"ok"}
curl -i https://YOUR-SERVICE-URL/expenses     # 401 unauthorized: auth works
```

Then build the app against it:

```bash
flutter run --dart-define=API_BASE_URL=https://YOUR-SERVICE-URL
```

Logs: `gcloud run services logs read paisapilot-api --limit 50`, or Cloud
console -> Cloud Run -> paisapilot-api -> Logs.

## Notes

- **Streaming:** Cloud Run streams the `/agent/chat` Server-Sent Events as they
  are produced; the 120 s timeout is far above a normal answer (2-5 s).
- **Cold starts:** with min instances 0 the first request after idling takes
  a few seconds. For the demo video, call `/health` first or set
  `--min-instances 1` for that day (costs a little).
- **Database:** run `migrations/001_init.sql` in the Supabase SQL editor before
  the first deploy.
