---
name: topaz-upscale
description: Upscale video or frame sequences with Topaz Video AI CLI for high quality output.
---

When asked to upscale:

1. Prefer upscaling the full clip before extracting frames if the source is soft.
2. If the goal is web hero visuals, create a short enhanced clip first, then extract key frames.

Template:
tvai -i "<INPUT_VIDEO>" -o "/Volumes/ExSSD/ai/projects/video-studio/output/<OUTPUT_NAME>.mp4"

If the user shares the installed Topaz model names, use those exact models in the command.
If model names are unknown, inspect local Topaz CLI help first, then build the command.