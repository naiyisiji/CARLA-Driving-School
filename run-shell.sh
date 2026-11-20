#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
IMAGE="${P123_IMAGE:-p123-carla:0.9.16}"
NAME="${P123_CLIENT_CONTAINER:-p123-client}"
AGENT="${P123_AGENT_DIR:-$HOME/p123_agent}"
[[ ! -e "$AGENT" || -d "$AGENT" ]] || { echo "Agent path is not a directory: $AGENT" >&2; exit 2; }
docker container inspect "$NAME" >/dev/null 2>&1 && { echo "Container already exists: $NAME. Collect/remove it first." >&2; exit 2; }
mkdir -p "$AGENT"
docker run --name "$NAME" -it --gpus all --network host --ipc=host --shm-size=2g \
  -e DISPLAY="${DISPLAY:-}" -e NVIDIA_DRIVER_CAPABILITIES=all \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  -v "${XAUTHORITY:-$HOME/.Xauthority}:/home/nasky/.Xauthority:ro" \
  -e XAUTHORITY=/home/nasky/.Xauthority \
  -v "$AGENT:/home/nasky/agent:ro" \
  "$IMAGE" /bin/bash
echo "Container stopped but retained: $NAME"
echo "Collect outputs with: bash $ROOT/collect-results.sh $NAME $HOME/P123_results"
