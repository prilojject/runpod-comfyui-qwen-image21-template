# ComfyUI + Qwen-Image-2.1 Uncensored (ChatR Labs Omni v0.2) for RunPod Pods
# ComfyUI v0.50.0 has native Qwen-Image-2.1 support (TextEncodeQwenImage21, QwenImage21Cache)
# and loads the INT8 ConvRot Comfy weights natively, so no custom nodes are installed.
FROM pytorch/pytorch:2.11.0-cuda12.8-cudnn9-runtime

ARG COMFYUI_REF=v0.50.0
ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    COMFYUI_DIR=/opt/ComfyUI

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl git openssh-server procps tini jq libgl1 libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/* && mkdir -p /run/sshd

RUN git clone --depth 1 --branch "${COMFYUI_REF}" https://github.com/comfyanonymous/ComfyUI.git "$COMFYUI_DIR" \
    && cd "$COMFYUI_DIR" \
    && pip install --break-system-packages -r requirements.txt "huggingface_hub[hf_xet]>=0.34" \
    && rm -rf /root/.cache

# ChatR Labs Omni v0.2 ComfyUI workflows (model names pointed at the INT8 files) + sample edit image
COPY workflows/ /opt/workflows/
COPY assets/woman.png /opt/workflows/woman.png
COPY start.sh /start.sh
RUN chmod +x /start.sh && bash -n /start.sh

EXPOSE 8188 22
ENTRYPOINT ["/usr/bin/tini", "-s", "-g", "--"]
CMD ["/start.sh"]
