#!/usr/bin/env bash
set -Eeuo pipefail
NAME="${1:-p123-client}"
OUT="${2:-$HOME/P123_results}"
STATUS="$(docker container inspect --format '{{.State.Status}}' "$NAME")"
[[ "$STATUS" == exited ]] || {
  echo "Exit the client before collecting results: $NAME (status: $STATUS)" >&2
  exit 2
}
mkdir -p "$OUT"
STAGE="$(mktemp -d -- "$OUT/.p123-results.XXXXXX")"
trap 'rm -rf -- "$STAGE"' EXIT
groups=()
for spec in \
  "p01:/home/nasky/carla_project/p01_rain_demo/runs" \
  "p01_rain_showcase:/home/nasky/carla_project/p01_rain_showcase/runs" \
  "p23:/home/nasky/carla_project/P02_P03_Continuous_v2.0.0/runs" \
  "p04:/home/nasky/carla_project/P04_P01Snow_Continuous_v1.0.0/runs"; do
  label="${spec%%:*}"
  path="${spec#*:}"
  mkdir -p "$STAGE/$label"
  if detail="$(LC_ALL=C docker cp "$NAME:$path/." "$STAGE/$label/" 2>&1)"; then
    groups+=("$label")
  elif [[ "$detail" == *"Could not find the file $path"* && "$detail" == *" in container "* ]]; then
    rmdir "$STAGE/$label"
  else
    printf '%s\n' "$detail" >&2
    echo "Results copy failed. Client container retained: $NAME" >&2
    exit 1
  fi
done
if (( ${#groups[@]} == 0 )); then
  echo "No recordings found. Client container retained: $NAME" >&2
  exit 2
fi
RESULT_DIR="$OUT/p123-results.${STAGE##*.}"
mv -T -- "$STAGE" "$RESULT_DIR"
for label in "${groups[@]}"; do
  echo "P123_RESULTS_COLLECTED: $label -> $RESULT_DIR/$label"
done
echo "P123_RESULTS_DIR: $RESULT_DIR"
docker rm "$NAME" >/dev/null
echo "P123_CLIENT_CONTAINER_REMOVED: $NAME"
