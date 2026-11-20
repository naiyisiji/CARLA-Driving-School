#!/usr/bin/env bash
set -Eeo pipefail
source /home/nasky/miniforge3/etc/profile.d/conda.sh
conda activate /home/nasky/miniforge3/envs/carla0916
set -u
if [[ -s /home/nasky/.p123_carla_pythonpath ]]; then
  P123_CARLA_PYTHONPATH="$(cat /home/nasky/.p123_carla_pythonpath)"
  if [[ -n "$P123_CARLA_PYTHONPATH" ]]; then
    export PYTHONPATH="$P123_CARLA_PYTHONPATH:${PYTHONPATH:-}"
  fi
fi
exec "$@"
