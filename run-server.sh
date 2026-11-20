#!/usr/bin/env bash
set -Eeuo pipefail
IMAGE="${P123_IMAGE:-p123-carla:0.9.16}"
docker run --rm --name "${P123_CONTAINER:-p123-carla-server}" --gpus all --network host --ipc=host --shm-size=2g \
  -e DISPLAY="${DISPLAY:-}" -e NVIDIA_DRIVER_CAPABILITIES=all \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  -v "${XAUTHORITY:-$HOME/.Xauthority}:/home/nasky/.Xauthority:ro" \
  -e XAUTHORITY=/home/nasky/.Xauthority \
  "$IMAGE" /home/nasky/simulators/CARLA_0.9.16/CarlaUE4.sh -quality-level=Epic -windowed
