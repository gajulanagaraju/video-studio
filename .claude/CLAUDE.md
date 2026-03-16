Project root is on external SSD at /Volumes/ExSSD/ai/projects/video-studio.

Project workflow:
1. Download source videos into /downloads with yt-dlp.
2. Trim or convert clips with ffmpeg into /clips.
3. Extract frames into /frames when needed.
4. Upscale source video or image sequences with Topaz Video AI CLI when needed.
5. Generate still images into /images for web scenes and posters.
6. Generate motion clips into /videos from still images or prompts.
7. Prepare final web assets in /output and /posters.
8. Build motion-based website sections in /website using generated video loops, poster frames, and optimized mp4 or webm files.

Rules:
- Keep all heavy media on SSD paths.
- Prefer mp4 h264 for browser playback.
- Generate a poster jpg for every hero or section video.
- Keep hero loops short, 4 to 8 seconds.
- Store reusable prompts in /prompts.
- When editing website assets, optimize for web delivery first.
- Prefer still image generation first, then video generation from approved stills.