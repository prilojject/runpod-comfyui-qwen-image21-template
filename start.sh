#!/usr/bin/env bash
# Starts ComfyUI on port 8188 and downloads Qwen-Image-2.1 Uncensored Omni v0.2 models into /workspace (pod volume).
# ComfyUI reads the models through symlinks, workflows are copied into user/default/workflows.
set -uo pipefail

COMFYUI_DIR="${COMFYUI_DIR:-/opt/ComfyUI}"
WS="${WORKSPACE_DIR:-/workspace}"
PORT="${COMFYUI_PORT:-8188}"
# All default sources are ungated, so no HF token is needed.
# Transformer: ChatR Labs Qwen-Image-2.1 Uncensored Omni v0.2, INT8 ConvRot Comfy layout (7.26 GB).
MODEL_REPO="${MODEL_REPO:-chatrlabs/Qwen-Image-2.1-Uncensored-Omni-Quantized}"
MODEL_REVISION="${MODEL_REVISION:-main}"
MODEL_FILE="${MODEL_FILE:-omni_v0.2/qwen-image-2.1-omni-v0.2-INT8-ConvRot-comfy.safetensors}"
# Turbo LoRAs (4-step and 8-step, CFG 1.0) used by the preloaded 4-step / 8-step workflows.
TURBO_FILES="${TURBO_FILES:-omni_v0.2/chatrlabs-omni-turbo-v0.2-4step-fp32.safetensors omni_v0.2/chatrlabs-omni-turbo-v0.2-8step-fp32.safetensors}"
DOWNLOAD_TURBO="${DOWNLOAD_TURBO:-true}"
# Text encoder (INT8 ConvRot, 9.35 GB, the one used by the official ComfyUI Qwen-Image-2.1 templates) and VAE.
BASE_REPO="${BASE_REPO:-Comfy-Org/Qwen-Image-2.1}"
TEXT_ENCODER_FILE="${TEXT_ENCODER_FILE:-text_encoders/qwen3vl_8b_int8_convrot.safetensors}"
VAE_FILE="${VAE_FILE:-vae/qwen_image_2.1_vae_bf16.safetensors}"
COMFY_EXTRA_ARGS="${COMFY_EXTRA_ARGS:-}"

MODELS="$WS/models"
LOG_DIR="$WS/logs"
DATA="$WS/comfyui"
STAGE="$WS/.downloads"
mkdir -p "$MODELS/diffusion_models" "$MODELS/text_encoders" "$MODELS/vae" "$MODELS/loras" "$LOG_DIR" \
  "$DATA/output" "$DATA/input" "$DATA/user" "$DATA/temp" "$WS/.cache" "$STAGE"
STATUS="$LOG_DIR/status.txt"
status() { echo "$(date -u '+%F %T UTC') $*" | tee -a "$STATUS"; }

# --- optional SSH (RunPod injects PUBLIC_KEY) ---
if [ -n "${PUBLIC_KEY:-}" ]; then
  mkdir -p ~/.ssh && chmod 700 ~/.ssh && echo "$PUBLIC_KEY" >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys
  ssh-keygen -A >/dev/null 2>&1; /usr/sbin/sshd || true
fi

nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader 2>/dev/null | tee -a "$STATUS"

# --- workflows + sample input (never overwrite user edits) ---
WF_DIR="$DATA/user/default/workflows"
mkdir -p "$WF_DIR"
for f in /opt/workflows/*.json; do
  [ -e "$WF_DIR/$(basename "$f")" ] || cp "$f" "$WF_DIR/"
done
[ -e "$DATA/input/woman.png" ] || cp /opt/workflows/woman.png "$DATA/input/"

# --- symlinks: ComfyUI model folders -> /workspace/models ---
for d in diffusion_models text_encoders vae loras model_patches checkpoints unet clip; do
  mkdir -p "$MODELS/$d"
  rm -rf "${COMFYUI_DIR:?}/models/$d"
  ln -sfn "$MODELS/$d" "$COMFYUI_DIR/models/$d"
done

export HF_HOME="$WS/.cache/huggingface"
export HF_XET_HIGH_PERFORMANCE=1

# fetch REPO REVISION FILE_IN_REPO DEST_DIR DEST_NAME
fetch() {
  local repo="$1" rev="$2" src="$3" destdir="$4" name="$5" i
  [ -s "$destdir/$name" ] && return 0
  for i in 1 2 3 4 5 6; do
    hf download "$repo" "$src" --revision "$rev" --local-dir "$STAGE" >> "$LOG_DIR/download.log" 2>&1
    if [ -s "$STAGE/$src" ]; then
      mv -f "$STAGE/$src" "$destdir/$name"
      status "  downloaded $name $(stat -c %s "$destdir/$name") bytes from $repo"
      return 0
    fi
    status "download attempt $i of $repo/$src incomplete (tail: $(tail -c 300 "$LOG_DIR/download.log" | tr '\n' ' ')), retrying in 15s"
    sleep 15
  done
  status "ERROR: could not download $repo/$src"
  return 1
}

download_models() {
  local t0 f
  t0=$(date +%s)
  status "download step start: transformer $MODEL_REPO/$MODEL_FILE, text encoder $BASE_REPO/$TEXT_ENCODER_FILE, vae $BASE_REPO/$VAE_FILE"
  ( while sleep 30; do status "download progress: $(du -sh "$MODELS" "$STAGE" 2>/dev/null | awk '{printf "%s %s; ", $1, $2}')"; done ) & local mon=$!
  fetch "$BASE_REPO" main "$VAE_FILE" "$MODELS/vae" "$(basename "$VAE_FILE")"
  fetch "$MODEL_REPO" "$MODEL_REVISION" "$MODEL_FILE" "$MODELS/diffusion_models" "$(basename "$MODEL_FILE")"
  fetch "$BASE_REPO" main "$TEXT_ENCODER_FILE" "$MODELS/text_encoders" "$(basename "$TEXT_ENCODER_FILE")"
  if [ "$DOWNLOAD_TURBO" = "true" ]; then
    for f in $TURBO_FILES; do fetch "$MODEL_REPO" "$MODEL_REVISION" "$f" "$MODELS/loras" "$(basename "$f")"; done
  fi
  kill $mon 2>/dev/null
  status "download step done in $(( $(date +%s) - t0 ))s, $(du -sh "$MODELS" | cut -f1) on disk"
  for f in "$MODELS"/diffusion_models/* "$MODELS"/text_encoders/* "$MODELS"/vae/* "$MODELS"/loras/*; do
    [ -f "$f" ] && status "  present $f $(stat -c %s "$f") bytes"
  done
}

# ComfyUI starts immediately so the UI is reachable while models download;
# the model lists refresh on page reload once the files are in place.
download_models &

status "starting ComfyUI on :$PORT"
cd "$COMFYUI_DIR"
while true; do
  python main.py --listen 0.0.0.0 --port "$PORT" \
    --output-directory "$DATA/output" --input-directory "$DATA/input" \
    --user-directory "$DATA/user" --temp-directory "$DATA/temp" \
    $COMFY_EXTRA_ARGS >> "$LOG_DIR/comfyui.log" 2>&1
  status "ComfyUI exited with code $?, restarting in 10s (see $LOG_DIR/comfyui.log)"
  sleep 10
done
