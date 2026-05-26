#!/bin/bash

# ── CONFIG ─────────────────────────────────────────────────────
FOLDER="$HOME/Desktop/YT-Upload"
PROCESSED="$HOME/Desktop/YT-Upload/.processed"
WEBHOOK="http://localhost:5678/webhook/cb5e8d65-4dcf-4207-b19d-39d22d1b75f5"
CONTAINER="n8n"
# ───────────────────────────────────────────────────────────────

mkdir -p "$PROCESSED"

echo "👀 Watching $FOLDER for new videos..."
echo "Press Ctrl+C to stop."
echo ""

while true; do
  for file in "$FOLDER"/*.mp4 "$FOLDER"/*.MP4 "$FOLDER"/*.mov "$FOLDER"/*.MOV; do
    [ -f "$file" ] || continue
    filename=$(basename "$file")

    if [ ! -f "$PROCESSED/$filename.done" ]; then
      echo "🎬 New video detected: $filename"

      # Copy file into n8n container's allowed directory
      echo "📦 Copying into n8n container..."
      docker cp "$file" "$CONTAINER:/home/node/.n8n-files/$filename"

      if [ $? -ne 0 ]; then
        echo "❌ Failed to copy file into container"
        continue
      fi

      # Fix permissions so n8n (node user) can read the file
      docker exec --user root "$CONTAINER" chmod 644 "/home/node/.n8n-files/$filename"
      docker exec --user root "$CONTAINER" chown node:node "/home/node/.n8n-files/$filename"

      # Notify n8n webhook with the file path inside container
      response=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$WEBHOOK" \
        -H "Content-Type: application/json" \
        -d "{\"fileName\": \"$filename\", \"filePath\": \"/home/node/.n8n-files/$filename\"}")

      if [ "$response" = "200" ]; then
        echo "✅ Sent to n8n: $filename"
        touch "$PROCESSED/$filename.done"
      else
        echo "❌ Webhook failed (HTTP $response) for: $filename"
      fi
    fi
  done
  sleep 30
done
