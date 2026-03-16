#!/usr/bin/env zsh
# still_to_hero.sh
# Takes an approved still image (and optional Veo video) and produces:
#   - /prompts/hero-clip-plan-<timestamp>.md   (Veo prompt plan)
#   - /output/hero-loop.mp4                    (web-ready h264 loop)
#   - /output/hero-loop.webm                   (VP9 fallback)
#   - /posters/hero-poster.jpg                 (poster frame)
#   - /website/public/media/                   (all three copied for Next.js)
#
# Usage:
#   ./still_to_hero.sh <still-image>               # plan only (no video yet)
#   ./still_to_hero.sh <still-image> <veo-video>   # full encode + deploy

set -euo pipefail

ROOT="${VIDEO_PROJECT_ROOT:-/Volumes/ExSSD/ai/projects/video-studio}"
WEBSITE_MEDIA="$ROOT/website/public/media"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# ── dependency check ──────────────────────────────────────────────────────────
if ! command -v ffmpeg &>/dev/null; then
  echo "ERROR: ffmpeg not found. Install with: brew install ffmpeg"
  exit 1
fi

# ── args ──────────────────────────────────────────────────────────────────────
if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <still-image> [veo-video]"
  echo ""
  echo "  still-image  Approved .jpg/.png from /images (or any path)"
  echo "  veo-video    Optional Veo-generated clip from /videos"
  exit 1
fi

STILL="$1"
VIDEO="${2:-}"

[[ -f "$STILL" ]] || { echo "ERROR: Still image not found: $STILL"; exit 1; }
[[ -n "$VIDEO" && ! -f "$VIDEO" ]] && { echo "ERROR: Video not found: $VIDEO"; exit 1; }

STILL_EXT="${STILL##*.}"
STILL_BASE="$(basename "$STILL" ".$STILL_EXT")"

# ── ensure directories exist ───────────────────────────────────────────────────
mkdir -p \
  "$ROOT/images" \
  "$ROOT/prompts" \
  "$ROOT/output" \
  "$ROOT/posters" \
  "$WEBSITE_MEDIA"

# ── 1. copy still to /images (if not already there) ───────────────────────────
DEST_STILL="$ROOT/images/${STILL_BASE}.${STILL_EXT}"
if [[ "$(realpath "$STILL")" != "$(realpath "$DEST_STILL" 2>/dev/null || echo '')" ]]; then
  cp "$STILL" "$DEST_STILL"
  echo "✓ Still copied to images/${STILL_BASE}.${STILL_EXT}"
fi

# ── 2. write Veo clip plan ─────────────────────────────────────────────────────
PLAN_FILE="$ROOT/prompts/hero-clip-plan-${TIMESTAMP}.md"
cat > "$PLAN_FILE" <<PLAN
# Hero Clip Plan — ${TIMESTAMP}

## Source Still
${DEST_STILL}

## Veo Prompt
Animate this still image as a seamless web hero loop.

- Camera: slow push in (subtle zoom, 0→5% over 5 seconds)
- Atmosphere: gentle light shift, soft environmental movement, light particles if applicable
- Duration: 5 seconds
- End frame must visually match start frame for a seamless loop
- No abrupt scene cuts, no strong subject distortion, no text in frame

## Target Settings
| Setting    | Value                    |
|------------|--------------------------|
| Duration   | 5 s                      |
| Resolution | 1920×1080 or source      |
| Format     | mp4 h264 (Veo output)    |
| Audio      | None                     |

## Next Step
Once Veo output is downloaded to /videos, run:
  ./scripts/still_to_hero.sh ${DEST_STILL} /videos/<veo-output>.mp4
PLAN

echo "✓ Clip plan written to prompts/hero-clip-plan-${TIMESTAMP}.md"

# ── 3. if no video, done ───────────────────────────────────────────────────────
if [[ -z "$VIDEO" ]]; then
  # Use still as poster placeholder so website loads without errors
  ffmpeg -y -i "$STILL" -q:v 3 "$WEBSITE_MEDIA/hero-poster.jpg" 2>/dev/null \
    || cp "$STILL" "$WEBSITE_MEDIA/hero-poster.jpg"
  cp "$DEST_STILL" "$ROOT/posters/hero-poster.jpg" 2>/dev/null || true

  echo ""
  echo "No video provided — still image set as poster placeholder."
  echo "Feed the clip plan to Veo, then re-run with the generated video."
  echo ""
  echo "  Plan:   $PLAN_FILE"
  echo "  Poster: $WEBSITE_MEDIA/hero-poster.jpg (placeholder)"
  exit 0
fi

# ── 4. encode web-ready h264 loop ─────────────────────────────────────────────
echo "→ Encoding hero-loop.mp4 ..."
ffmpeg -y -i "$VIDEO" \
  -t 8 \
  -c:v libx264 \
  -crf 23 \
  -preset slow \
  -profile:v high \
  -level:v 4.1 \
  -pix_fmt yuv420p \
  -vf "scale='min(1920,iw)':'min(1080,ih)':force_original_aspect_ratio=decrease,scale=trunc(iw/2)*2:trunc(ih/2)*2" \
  -movflags +faststart \
  -an \
  "$ROOT/output/hero-loop.mp4"
echo "✓ hero-loop.mp4 encoded"

# ── 5. extract poster frame at 1 second ───────────────────────────────────────
echo "→ Extracting poster frame ..."
ffmpeg -y \
  -ss 00:00:01 \
  -i "$ROOT/output/hero-loop.mp4" \
  -frames:v 1 \
  -update 1 \
  -q:v 3 \
  "$ROOT/posters/hero-poster.jpg"
echo "✓ hero-poster.jpg extracted"

# ── 6. encode VP9/WebM fallback ───────────────────────────────────────────────
echo "→ Encoding hero-loop.webm (VP9 fallback) ..."
ffmpeg -y -i "$ROOT/output/hero-loop.mp4" \
  -c:v libvpx-vp9 \
  -b:v 0 \
  -crf 33 \
  -deadline good \
  -cpu-used 2 \
  -row-mt 1 \
  -an \
  "$ROOT/output/hero-loop.webm"
echo "✓ hero-loop.webm encoded"

# ── 7. copy to website/public/media ───────────────────────────────────────────
echo "→ Deploying to website/public/media ..."
cp "$ROOT/output/hero-loop.mp4"    "$WEBSITE_MEDIA/hero-loop.mp4"
cp "$ROOT/output/hero-loop.webm"   "$WEBSITE_MEDIA/hero-loop.webm"
cp "$ROOT/posters/hero-poster.jpg" "$WEBSITE_MEDIA/hero-poster.jpg"

# ── summary ───────────────────────────────────────────────────────────────────
MP4_SIZE=$(du -sh "$ROOT/output/hero-loop.mp4" | cut -f1)
WEBM_SIZE=$(du -sh "$ROOT/output/hero-loop.webm" | cut -f1)
POSTER_SIZE=$(du -sh "$ROOT/posters/hero-poster.jpg" | cut -f1)

echo ""
echo "────────────────────────────────────────"
echo "  hero-loop.mp4    $MP4_SIZE"
echo "  hero-loop.webm   $WEBM_SIZE"
echo "  hero-poster.jpg  $POSTER_SIZE"
echo "────────────────────────────────────────"
echo "  Plan:    $PLAN_FILE"
echo "  Web:     $WEBSITE_MEDIA/"
echo "  Start:   cd website && npm run dev"
echo "────────────────────────────────────────"
