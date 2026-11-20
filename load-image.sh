#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$ROOT"
read -r checksum archived_path < image.tar.sha256
if [[ ! "$checksum" =~ ^[[:xdigit:]]{64}$ || "${archived_path##*/}" != image.tar ]]; then
  echo "Invalid image.tar.sha256" >&2
  exit 2
fi
printf '%s  image.tar\n' "$checksum" | sha256sum -c -
docker load -i image.tar
echo "P123_IMAGE_LOAD_OK"
