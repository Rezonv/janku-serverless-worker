# syntax=docker/dockerfile:1
FROM runpod/worker-comfyui:5.5.0-base
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
RUN apt-get update && apt-get install -y wget curl
COPY models.txt /opt/janku-models.txt
# Bind existing download configuration only at build time. Never log the URL with credentials.
RUN --mount=type=bind,source=download_model.sh,target=/tmp/download-config,readonly \
    set -eu && \
    token="$(sed -n 's/^TOKEN="\([^"]*\)".*/\1/p' /tmp/download-config)" && \
    test -n "$token" && \
    cd /comfyui/models && mkdir -p checkpoints embeddings loras && \
    while read -r id file sha; do \
        echo "Installing $file"; \
        curl -A "Mozilla/5.0" --fail --silent --show-error --location --retry 3 -H "Authorization: Bearer $token" "https://civitai.com/api/download/models/$id" -o "$file"; \
        echo "$sha  $file" | sha256sum -c -; \
    done < /opt/janku-models.txt
COPY loras/ /comfyui/models/loras/
RUN test -s /comfyui/models/loras/rinshuang_cryo11.safetensors
# Keep the existing v6 and character models intact. Verify the original Y25 checkpoint.
RUN cd /comfyui/models/checkpoints && \
    curl -fsSL --retry 3 "https://huggingface.co/mrGMD/JANKUV4NSFWTrainedNoobaiEPS_v40/resolve/main/JANKUV4NSFWTrainedNoobaiEPS_v40.safetensors" -o JANKU-v4.safetensors && \
    echo "59225eddc35fb900bf88744a020a179b2bfc1fb2fc77751402f63c1f64241257  JANKU-v4.safetensors" | sha256sum -c - && \
    test -s JANKUTrainedNoobaiRouwei_v60.safetensors
# Remacri 4x upscaler for the Y25 3x hires pass (same file/SHA as Civitai version 164821) | 2026-12-16 | rezonv1
RUN mkdir -p /comfyui/models/upscale_models && cd /comfyui/models/upscale_models && \
    curl -fsSL --retry 3 "https://huggingface.co/LyliaEngine/4x_foolhardy_Remacri/resolve/main/4x_foolhardy_Remacri.safetensors" -o 4x_foolhardy_Remacri.safetensors && \
    echo "ac3e6cc5b5740c308e7f1f484da7030ae5bd0c1d33433cffcefc42e03704a036  4x_foolhardy_Remacri.safetensors" | sha256sum -c -
# NoobAI SDXL ControlNet canny (fp16) for composition-locked renders (Eugeoter/noob-sdxl-controlnet-canny) | 2026-12-16 | rezonv1
RUN mkdir -p /comfyui/models/controlnet && cd /comfyui/models/controlnet && \
    curl -fsSL --retry 3 "https://huggingface.co/Eugeoter/noob-sdxl-controlnet-canny/resolve/main/noob_sdxl_controlnet_canny.fp16.safetensors" -o noob_sdxl_controlnet_canny.fp16.safetensors && \
    echo "e37bcdb2f4a6d1782daf6a943a326bee6e6d3027c34f6016460a2c937ba9fba0  noob_sdxl_controlnet_canny.fp16.safetensors" | sha256sum -c -
CMD ["/start.sh"]
