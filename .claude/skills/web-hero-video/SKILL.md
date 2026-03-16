---
name: web-hero-video
description: Prepare short motion assets for website hero sections and scrolling sections.
---

When asked to prepare a motion website asset:

1. Use either:
   - a trimmed real video clip from /clips
   - a generated video from /videos
2. Create a short loop, target 4 to 8 seconds
3. Export web-ready mp4
4. Extract one poster frame as jpg
5. Save outputs into /output and /posters
6. Recommend one background version and one focal version

Useful commands:

Trim:
ffmpeg -ss 00:00:03 -t 6 -i "<INPUT_VIDEO>" -c:v libx264 -crf 18 -preset slow -an "/Volumes/ExSSD/ai/projects/video-studio/output/hero-loop.mp4"

Poster:
ffmpeg -ss 00:00:04 -i "/Volumes/ExSSD/ai/projects/video-studio/output/hero-loop.mp4" -frames:v 1 "/Volumes/ExSSD/ai/projects/video-studio/posters/hero-poster.jpg"

Webm optional:
ffmpeg -i "/Volumes/ExSSD/ai/projects/video-studio/output/hero-loop.mp4" -c:v libvpx-vp9 -b:v 0 -crf 30 -an "/Volumes/ExSSD/ai/projects/video-studio/output/hero-loop.webm"