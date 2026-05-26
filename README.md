# YT Automation

Fully automated YouTube upload + publish pipeline using n8n, Airtable, and a Mac folder watcher.

## How it works

```
Drop video → watch-folder.sh → n8n webhook → Upload to YouTube (private) → Log to Airtable
                                                         ↓ (after 24 hours)
                                              Auto-publish to public + mark Airtable as published
```

## Files

| File | Purpose |
|------|---------|
| `watch-folder.sh` | Watches `~/Desktop/YT-Upload` every 30s, copies new videos into n8n and triggers the webhook |
| `docker-compose.yml` | Runs n8n locally via Docker |
| `yt-upload-workflow.json` | n8n workflow: detects video → uploads to YouTube as private draft → logs to Airtable |
| `yt-autopublish-workflow.json` | n8n workflow: runs hourly, publishes drafts older than 24hrs |
| `setup-airtable.sh` | One-time script to create the Airtable base + table + all fields |

## Setup

### 1. Prerequisites
- Docker Desktop
- [Airtable](https://airtable.com) account
- Google Cloud project with YouTube Data API v3 enabled and an OAuth 2.0 Web client

### 2. Start n8n
```bash
docker compose up -d
```
Open [http://localhost:5678](http://localhost:5678) and create an account.

### 3. Set up Airtable
```bash
bash setup-airtable.sh <AIRTABLE_PAT> <WORKSPACE_ID>
```
- Get your PAT at [airtable.com/create/tokens](https://airtable.com/create/tokens) with scopes: `schema.bases:write`, `data.records:write`, `data.records:read`
- Workspace ID is in the URL: `airtable.com/wspXXXXXX`

This creates the **YT Automation** base with a **Videos** table and patches both workflow JSONs with the real IDs.

### 4. Import workflows into n8n
Import `yt-upload-workflow.json` and `yt-autopublish-workflow.json` via n8n → Workflows → Import from file.

### 5. Connect credentials in n8n
- **YouTube OAuth2 API** — use your Google OAuth client ID + secret, then click Sign in with Google
  - Add `http://localhost:5678/rest/oauth2-credential/callback` to your OAuth client's Authorized redirect URIs in Google Cloud Console
- **Airtable Personal Access Token** — paste your PAT

### 6. Activate both workflows
Click **Publish** in the top right of each workflow.

### 7. Start the folder watcher
```bash
cd "/path/to/YT Automation"
bash watch-folder.sh
```

## Usage

Drop any `.mp4` or `.mov` file into `~/Desktop/YT-Upload`.

**Filename conventions:**
- `crazy-kills-001.mp4` → uploaded as a **Short** with title `Crazy Kills #1 #Shorts`
- `gameplay-001.mp4` → uploaded as a **Regular** video with title `Gameplay #1`

The number at the end of the filename becomes the serial number.

## Airtable fields

| Field | Type | Description |
|-------|------|-------------|
| Video ID | Text | YouTube video ID |
| Title | Text | Auto-generated title |
| Type | Select | Short / Regular |
| Serial | Number | Episode number |
| Status | Select | draft → published |
| Uploaded At | DateTime | Upload timestamp |
| File Name | Text | Original filename |
| YouTube URL | URL | Direct link to video |
