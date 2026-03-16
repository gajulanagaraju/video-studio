#!/usr/bin/env zsh
# generate_image.sh
# Feeds a prompt file directly to Nano Banana (Gemini image generation API)
# and saves the output image into /images/.
#
# Usage:
#   ./scripts/generate_image.sh <prompt-file> [output-name] [model]
#
# Examples:
#   ./scripts/generate_image.sh prompts/austin_hero_prompt.txt austin_hero_bg
#   ./scripts/generate_image.sh prompts/austin_hero_prompt.txt austin_hero_bg pro
#
# Models (third arg):
#   flash  →  gemini-3.1-flash-image-preview   (Nano Banana 2 — fast, default)
#   pro    →  gemini-3-pro-image-preview        (Nano Banana Pro — highest quality)
#   std    →  gemini-2.5-flash-image            (Nano Banana — high volume)
#
# Requirements:
#   export GEMINI_API_KEY="your-key"   # from https://aistudio.google.com/apikey
#   brew install curl                  # pre-installed on macOS
#   python3                            # pre-installed on macOS

set -euo pipefail

ROOT="${VIDEO_PROJECT_ROOT:-/Volumes/ExSSD/ai/projects/video-studio}"

# ── dependency checks ──────────────────────────────────────────────────────────
if [[ -z "${GEMINI_API_KEY:-}" ]]; then
  echo ""
  echo "ERROR: GEMINI_API_KEY is not set."
  echo ""
  echo "  1. Get a free key at: https://aistudio.google.com/apikey"
  echo "  2. Add to your shell:  echo 'export GEMINI_API_KEY=your-key' >> ~/.zshrc"
  echo "  3. Reload:             source ~/.zshrc"
  echo ""
  exit 1
fi

command -v curl   &>/dev/null || { echo "ERROR: curl not found"; exit 1; }
command -v python3 &>/dev/null || { echo "ERROR: python3 not found"; exit 1; }

# ── args ──────────────────────────────────────────────────────────────────────
if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <prompt-file> [output-name] [flash|pro|std]"
  exit 1
fi

PROMPT_FILE="$1"
OUTPUT_NAME="${2:-image_$(date +%Y%m%d_%H%M%S)}"
MODEL_ARG="${3:-flash}"

[[ -f "$PROMPT_FILE" ]] || { echo "ERROR: Prompt file not found: $PROMPT_FILE"; exit 1; }

# ── model selection ────────────────────────────────────────────────────────────
case "$MODEL_ARG" in
  pro)   MODEL="gemini-3-pro-image-preview"       ; LABEL="Nano Banana Pro" ;;
  std)   MODEL="gemini-2.5-flash-image"           ; LABEL="Nano Banana"     ;;
  flash) MODEL="gemini-3.1-flash-image-preview"   ; LABEL="Nano Banana 2"   ;;
  *)     MODEL="gemini-3.1-flash-image-preview"   ; LABEL="Nano Banana 2"   ;;
esac

# ── output path ────────────────────────────────────────────────────────────────
mkdir -p "$ROOT/images"
OUTPUT_FILE="$ROOT/images/${OUTPUT_NAME}.png"
RESPONSE_FILE="/tmp/nb_response_$$.json"

echo ""
echo "  Model:   $LABEL ($MODEL)"
echo "  Prompt:  $PROMPT_FILE"
echo "  Output:  $OUTPUT_FILE"
echo ""
echo "→ Sending prompt to Nano Banana ..."

# ── build payload and call API ─────────────────────────────────────────────────
python3 - <<PYEOF
import json, sys, subprocess, os, base64, pathlib

prompt_path = "$PROMPT_FILE"
raw = pathlib.Path(prompt_path).read_text()

# Extract text between ─── PROMPT ─── and the next ─── block
lines = raw.split('\n')
capture = False
extracted = []
for line in lines:
    if '────' in line and 'PROMPT' in line:
        capture = True
        continue
    if capture and '────' in line:
        break
    if capture:
        extracted.append(line)

prompt_text = '\n'.join(extracted).strip() if extracted else raw.strip()

payload = {
    "contents": [{
        "parts": [{"text": prompt_text}]
    }],
    "generationConfig": {
        "responseModalities": ["TEXT", "IMAGE"],
        "imageConfig": {
            "aspectRatio": "16:9",
            "imageSize": "2K"
        }
    }
}

payload_path = "/tmp/nb_payload_$$.json"
with open(payload_path, "w") as f:
    json.dump(payload, f)

api_key  = os.environ["GEMINI_API_KEY"]
model    = "$MODEL"
endpoint = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"

result = subprocess.run([
    "curl", "-s", "-w", "\n%{http_code}",
    "-X", "POST",
    "-H", "Content-Type: application/json",
    "-H", f"x-goog-api-key: {api_key}",
    endpoint,
    "-d", f"@{payload_path}"
], capture_output=True, text=True)

os.unlink(payload_path)

output_lines = result.stdout.strip().rsplit('\n', 1)
body         = output_lines[0]
http_status  = output_lines[1] if len(output_lines) > 1 else "000"

if http_status != "200":
    print(f"ERROR: API returned HTTP {http_status}")
    try:
        err = json.loads(body)
        print(json.dumps(err.get("error", err), indent=2))
    except Exception:
        print(body[:800])
    sys.exit(1)

try:
    resp = json.loads(body)
except Exception as e:
    print(f"ERROR: Could not parse API response: {e}")
    print(body[:800])
    sys.exit(1)

# Extract image from response
image_b64 = None
for candidate in resp.get("candidates", []):
    for part in candidate.get("content", {}).get("parts", []):
        if "inline_data" in part:
            image_b64 = part["inline_data"]["data"]
            break
    if image_b64:
        break

if not image_b64:
    print("ERROR: No image returned in API response.")
    # Show any text parts for debugging
    for candidate in resp.get("candidates", []):
        for part in candidate.get("content", {}).get("parts", []):
            if "text" in part:
                print("API text:", part["text"][:400])
    sys.exit(1)

out_path = "$OUTPUT_FILE"
with open(out_path, "wb") as f:
    f.write(base64.b64decode(image_b64))

size_kb = pathlib.Path(out_path).stat().st_size // 1024
print(f"✓ Image saved: {out_path}  ({size_kb} KB)")
PYEOF

echo ""
echo "────────────────────────────────────────────────────────"
echo "  Saved:  $OUTPUT_FILE"
echo ""
echo "  Preview (macOS):"
echo "    open $OUTPUT_FILE"
echo ""
echo "  Next steps when approved:"
echo "    1. Copy to /images if not already there"
echo "    2. Run /veo-video to generate motion clip"
echo "    3. Run: ./scripts/still_to_hero.sh $OUTPUT_FILE /videos/<veo-output>.mp4"
echo "────────────────────────────────────────────────────────"
