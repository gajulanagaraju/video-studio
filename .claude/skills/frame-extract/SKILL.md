---
name: frame-extract
description: Extract high quality frames from a clip into the frames folder.
---

When asked to extract frames:

Default command:
ffmpeg -i "<INPUT_VIDEO>" -q:v 1 "/Volumes/ExSSD/ai/projects/video-studio/frames/frame_%05d.jpg"

For fixed fps extraction:
ffmpeg -i "<INPUT_VIDEO>" -vf "fps=2" -q:v 1 "/Volumes/ExSSD/ai/projects/video-studio/frames/frame_%05d.jpg"

For PNG sequence:
ffmpeg -i "<INPUT_VIDEO>" "/Volumes/ExSSD/ai/projects/video-studio/frames/frame_%05d.png"