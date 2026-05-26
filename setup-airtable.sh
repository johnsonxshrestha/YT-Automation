#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# Airtable YT Automation – Base + Table Setup Script
# Creates: base "YT Automation" with table "Videos" and all required fields
# ─────────────────────────────────────────────────────────────────────────────

set -e

# ── ARGS ─────────────────────────────────────────────────────────────────────
PAT="${1:-}"
WORKSPACE_ID="${2:-}"

if [ -z "$PAT" ] || [ -z "$WORKSPACE_ID" ]; then
  echo ""
  echo "Usage: bash setup-airtable.sh <PERSONAL_ACCESS_TOKEN> <WORKSPACE_ID>"
  echo ""
  echo "How to get these:"
  echo "  PAT          → airtable.com/create/tokens  (need scopes: schema.bases:write, data.records:write)"
  echo "  Workspace ID → airtable.com/  then look at the URL: airtable.com/<workspaceId>"
  echo "                 It starts with 'wspc'"
  echo ""
  exit 1
fi

echo ""
echo "🚀 Creating Airtable base + table..."
echo ""

# ── CREATE BASE + TABLE + FIELDS IN ONE CALL ──────────────────────────────
RESPONSE=$(curl -s -X POST "https://api.airtable.com/v0/meta/bases" \
  -H "Authorization: Bearer $PAT" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "YT Automation",
    "workspaceId": "'"$WORKSPACE_ID"'",
    "tables": [
      {
        "name": "Videos",
        "fields": [
          {
            "name": "Video ID",
            "type": "singleLineText"
          },
          {
            "name": "Title",
            "type": "singleLineText"
          },
          {
            "name": "Type",
            "type": "singleSelect",
            "options": {
              "choices": [
                { "name": "Short",   "color": "redLight2" },
                { "name": "Regular", "color": "blueLight2" }
              ]
            }
          },
          {
            "name": "Serial",
            "type": "number",
            "options": { "precision": 0 }
          },
          {
            "name": "Status",
            "type": "singleSelect",
            "options": {
              "choices": [
                { "name": "draft",     "color": "yellowLight2" },
                { "name": "published", "color": "greenLight2" }
              ]
            }
          },
          {
            "name": "Uploaded At",
            "type": "dateTime",
            "options": {
              "timeZone": "client",
              "dateFormat":   { "name": "iso" },
              "timeFormat":   { "name": "24hour" }
            }
          },
          {
            "name": "File Name",
            "type": "singleLineText"
          },
          {
            "name": "YouTube URL",
            "type": "url"
          }
        ]
      }
    ]
  }')

# ── PARSE IDs ─────────────────────────────────────────────────────────────
BASE_ID=$(echo "$RESPONSE" | grep -o '"id":"app[^"]*"' | head -1 | sed 's/"id":"//;s/"//')
TABLE_ID=$(echo "$RESPONSE" | grep -o '"id":"tbl[^"]*"' | head -1 | sed 's/"id":"//;s/"//')

if [ -z "$BASE_ID" ] || [ -z "$TABLE_ID" ]; then
  echo "❌ Something went wrong. Full API response:"
  echo "$RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$RESPONSE"
  echo ""
  echo "Common issues:"
  echo "  • Token missing scopes: schema.bases:write"
  echo "  • Wrong workspace ID (must start with 'wspc')"
  exit 1
fi

echo "✅ Base created!   Base ID  : $BASE_ID"
echo "✅ Table created!  Table ID : $TABLE_ID"
echo ""

# ── PATCH WORKFLOWS ──────────────────────────────────────────────────────────
UPLOAD_FILE="$(dirname "$0")/yt-upload-workflow.json"
PUBLISH_FILE="$(dirname "$0")/yt-autopublish-workflow.json"

if [ -f "$UPLOAD_FILE" ]; then
  sed -i '' "s/YOUR_AIRTABLE_BASE_ID/$BASE_ID/g"   "$UPLOAD_FILE"
  sed -i '' "s/YOUR_AIRTABLE_TABLE_ID/$TABLE_ID/g" "$UPLOAD_FILE"
  echo "✅ Patched yt-upload-workflow.json"
fi

if [ -f "$PUBLISH_FILE" ]; then
  sed -i '' "s/YOUR_AIRTABLE_BASE_ID/$BASE_ID/g"   "$PUBLISH_FILE"
  sed -i '' "s/YOUR_AIRTABLE_TABLE_ID/$TABLE_ID/g" "$PUBLISH_FILE"
  echo "✅ Patched yt-autopublish-workflow.json"
fi

echo ""
echo "──────────────────────────────────────────────────────"
echo "  🎉 All done! Next steps:"
echo ""
echo "  1. Import both workflow JSONs into n8n"
echo "  2. Connect credentials:"
echo "       • YouTube OAuth2 API  (use the client_secret_*.json file)"
echo "       • Airtable Personal Access Token"
echo "  3. Drop a video in ~/Desktop/YT-Upload and run watch-folder.sh"
echo "──────────────────────────────────────────────────────"
echo ""
echo "  Base URL: https://airtable.com/$BASE_ID"
echo ""
