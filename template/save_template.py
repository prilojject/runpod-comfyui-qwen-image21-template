import json, os, urllib.request
here = os.path.dirname(__file__)
readme = open(os.path.join(here, "template-readme.md")).read()
inp = {
  "name": "ComfyUI + Qwen-Image-2.1 Uncensored (Text-to-Image & Image Editing)",
  "imageName": "ghcr.io/prilojject/runpod-comfyui-qwen-image21-template:latest",
  "isPublic": True,
  "isServerless": False,
  "containerDiskInGb": 30,
  "volumeInGb": 50,
  "volumeMountPath": "/workspace",
  "ports": "8188/http,22/tcp",
  "dockerArgs": "",
  "env": [
    {"key": "MODEL_REPO", "value": "chatrlabs/Qwen-Image-2.1-Uncensored-Omni-Quantized"},
    {"key": "MODEL_REVISION", "value": "main"},
    {"key": "MODEL_FILE", "value": "omni_v0.2/qwen-image-2.1-omni-v0.2-INT8-ConvRot-comfy.safetensors"},
    {"key": "DOWNLOAD_TURBO", "value": "true"},
  ],
  "readme": readme,
  "category": "NVIDIA",
}
json.dump(inp, open(os.path.join(here, "runpod-template.json"), "w"), indent=2)
q = """mutation($i: SaveTemplateInput){ saveTemplate(input:$i){ id name isPublic imageName containerDiskInGb volumeInGb volumeMountPath ports isServerless env { key value } } }"""
r = urllib.request.Request("https://api.runpod.io/graphql", json.dumps({"query": q, "variables": {"i": inp}}).encode(),
    {"Authorization": "Bearer " + os.environ["RUNPOD_API_KEY"], "Content-Type": "application/json", "User-Agent": "rp-helper"})
out = urllib.request.urlopen(r, timeout=60).read().decode()
print(out)
open(os.path.join(here, "saved.json"), "w").write(out)
