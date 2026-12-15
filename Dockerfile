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
CMD ["/start.sh"]
