# ComfyUI + Qwen-Image-2.1 Uncensored (Text-to-Image & Image Editing)

<p align="center">
  <a href="https://console.runpod.io/deploy?template=TEMPLATE_ID"><img src="assets/deploy-on-runpod.svg" alt="Deploy on RunPod" height="32"></a>
</p>

One-click [RunPod](https://www.runpod.io/) Pod template: [ComfyUI](https://github.com/comfyanonymous/ComfyUI) with **Qwen-Image-2.1 Uncensored Omni v0.2** (ChatR Labs) ready for **text-to-image** and **image editing**.

- **UI:** ComfyUI v0.50.0 (native Qwen-Image-2.1 support, no custom nodes), PyTorch 2.11 / CUDA 12.8.
- **Models (downloaded on first boot, ~18.6 GB), all from ungated repos, no Hugging Face token:**
  - `diffusion_models/qwen-image-2.1-omni-v0.2-INT8-ConvRot-comfy.safetensors` (7.26 GB), from `chatrlabs/Qwen-Image-2.1-Uncensored-Omni-Quantized`
  - `text_encoders/qwen3vl_8b_int8_convrot.safetensors` (9.35 GB) and `vae/qwen_image_2.1_vae_bf16.safetensors` (0.68 GB), from `Comfy-Org/Qwen-Image-2.1`
  - `loras/chatrlabs-omni-turbo-v0.2-4step-fp32.safetensors` and `loras/chatrlabs-omni-turbo-v0.2-8step-fp32.safetensors` (0.67 GB each), from the same ChatR Labs repo
- **Workflows preloaded** in the *Workflows* panel (ChatR Labs Omni v0.2 examples, with the model pickers set to the INT8 files above): `omni-v0.2-35step-t2i`, `omni-v0.2-35step-i2i`, `omni-v0.2-8step-t2i`, `omni-v0.2-8step-i2i`, `omni-v0.2-4step-t2i`, `omni-v0.2-4step-i2i`. The sample edit image `woman.png` is in the input folder.
- **GPU:** one 24 GB GPU (RTX 3090, RTX 4090, RTX A5000, L4) or bigger.
- **Image:** `ghcr.io/prilojject/runpod-comfyui-qwen-image21-template:latest` (built by GitHub Actions from this repo).

## Quick start on RunPod

**Deploy:** https://console.runpod.io/deploy?template=TEMPLATE_ID

1. Deploy the template on a **24 GB GPU** or bigger.
2. Open **Connect → HTTP 8188**. ComfyUI loads while the models download (~18.6 GB, first boot only). Reload the page when the download is done.
3. Open **Workflows → omni-v0.2-35step-t2i** (quality, 35 steps, CFG 5) or **omni-v0.2-8step-t2i** (Turbo, 8 steps, CFG 1), write a prompt, press **Run**. For editing use the `*-i2i` workflows and upload an image.

Outputs are saved to `/workspace/comfyui/output/`.

## Environment variables

| Variable | Default | Meaning |
|---|---|---|
| `MODEL_REPO` | `chatrlabs/Qwen-Image-2.1-Uncensored-Omni-Quantized` | Source repo for the transformer and Turbo LoRAs |
| `MODEL_REVISION` | `main` | Repo revision |
| `MODEL_FILE` | `omni_v0.2/qwen-image-2.1-omni-v0.2-INT8-ConvRot-comfy.safetensors` | Transformer file inside `MODEL_REPO`. Other Comfy-layout builds in that folder work too (for example the BF16 safetensors on a larger GPU); then select that file name in the workflow's Load Diffusion Model node |
| `DOWNLOAD_TURBO` | `true` | Downloads the 4-step and 8-step Turbo LoRAs. Keep it on: the preloaded 4-step and 8-step workflows fail validation without them |
| `TEXT_ENCODER_FILE` | `text_encoders/qwen3vl_8b_int8_convrot.safetensors` | Text encoder inside `Comfy-Org/Qwen-Image-2.1` |
| `HF_TOKEN` | empty | Only needed for gated/private repos |
| `COMFY_EXTRA_ARGS` | empty | Extra `main.py` flags (e.g. `--lowvram`) |

## Storage

Models, outputs, inputs, workflows and logs live under `/workspace` (template default: 50 GB volume): `/workspace/models`, `/workspace/comfyui/{output,input,user}`, `/workspace/logs` (`status.txt`, `download.log`, `comfyui.log`). Restarts reuse the downloaded models.

## Measured test

MEASURED

License: MIT (this repo). Qwen-Image-2.1 weights are under the Qwen Research License; ComfyUI is GPL-3.0.
