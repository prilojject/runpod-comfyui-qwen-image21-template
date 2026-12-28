# ComfyUI + Qwen-Image-2.1 Uncensored (Text-to-Image & Image Editing)

One-click RunPod Pod template: ComfyUI v0.50.0 with Qwen-Image-2.1 Uncensored Omni v0.2 (ChatR Labs) ready for text-to-image and image editing.

- **No Hugging Face token needed.** All files come from ungated repos: the INT8 ConvRot transformer and the 4-step / 8-step Turbo LoRAs from `chatrlabs/Qwen-Image-2.1-Uncensored-Omni-Quantized`, the INT8 ConvRot Qwen3-VL 8B text encoder and the BF16 VAE from `Comfy-Org/Qwen-Image-2.1`.
- **Models downloaded on first boot (~18.6 GB):** transformer INT8 7.26 GB, text encoder INT8 9.35 GB, VAE 0.68 GB, Turbo LoRAs 0.67 GB each.
- **Workflows preloaded:** `omni-v0.2-35step-t2i`, `omni-v0.2-35step-i2i` (quality, 35 steps, CFG 5), plus `omni-v0.2-8step-*` and `omni-v0.2-4step-*` Turbo workflows. Sample edit image `woman.png` is in the input folder.
- **GPU:** one 24 GB GPU (RTX 3090, RTX 4090, RTX A5000, L4) or bigger.
- **Measured on SECURE RTX A5000 24 GB (2026-12-28):** 1024x1024 text-to-image with the 35-step workflow in 166 s; 8-step Turbo text-to-image in 24 s; 35-step image edit in 166 s.

## Quick start

1. Deploy on a 24 GB GPU.
2. Open Connect -> HTTP 8188. ComfyUI starts while models download on first boot. Reload the page when the download finishes.
3. Open Workflows -> omni-v0.2-35step-t2i, write a prompt, press Run.

Outputs: `/workspace/comfyui/output/`. Logs: `/workspace/logs/`.

Storage: 30 GB container disk, 50 GB volume at `/workspace`.

Source: https://github.com/prilojject/runpod-comfyui-qwen-image21-template
Image: ghcr.io/prilojject/runpod-comfyui-qwen-image21-template:latest
