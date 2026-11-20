#!/usr/bin/env bash
set -Eeuo pipefail
[[ "$(id -u)" -ne 0 ]] || { echo "Do not run docker build helper as root; use configured Docker group." >&2; exit 2; }
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
IMAGE="${P123_IMAGE:-p123-carla:0.9.16}"
UID_VALUE="${P123_UID:-$(id -u)}"
GID_VALUE="${P123_GID:-$(id -g)}"
cd "$ROOT"
sha256sum --strict -c BUNDLE_SHA256SUMS
docker build --pull=false --build-arg P123_UID="$UID_VALUE" --build-arg P123_GID="$GID_VALUE" -t "$IMAGE" .
docker image inspect "$IMAGE" >/dev/null
archive_tmp=""
checksum_tmp=""
trap 'rm -f -- "$archive_tmp" "$checksum_tmp"' EXIT
archive_tmp="$(mktemp .image.tar.XXXXXX)"
checksum_tmp="$(mktemp .image.tar.sha256.XXXXXX)"
docker save --output "$archive_tmp" "$IMAGE"
checksum="$(sha256sum -- "$archive_tmp")"
printf '%s  image.tar\n' "${checksum%% *}" > "$checksum_tmp"
mv -f -- "$archive_tmp" image.tar
mv -f -- "$checksum_tmp" image.tar.sha256
echo "P123_IMAGE_BUILD_OK: $IMAGE"
echo "P123_IMAGE_ARCHIVE: $ROOT/image.tar"
