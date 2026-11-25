# CARLA Driving School

[中文](#中文) · [English](#english)

## 中文

仓库提供 CARLA 驾驶学校 P01–P04 的 Docker 部署脚本、依赖清单、Miniforge 安装器和 Python wheels。CARLA 0.9.16、场景源码和已 Cook 的资源随 [Release `transfer-20261121-023504`](https://github.com/naiyisiji/CARLA-Driving-School/releases/tag/transfer-20261121-023504) 的 10 个分卷交付。

这是私有仓库。访问仓库、下载代码 ZIP 或获取 Release 资产，都需要登录有访问权限的 GitHub 账号。受邀协作者须先接受邀请。

### 1. 下载部署代码

登录 GitHub 后，在浏览器中[下载代码 ZIP](https://github.com/naiyisiji/CARLA-Driving-School/archive/refs/heads/main.zip)，解压后进入包含 `verify_bundle.py` 的目录。也可以使用 GitHub CLI 登录同一个账号并克隆仓库。

```bash
gh auth login --hostname github.com --git-protocol https
gh repo clone naiyisiji/CARLA-Driving-School
cd CARLA-Driving-School
```

### 2. 下载、校验并合并归档

在 Ubuntu 的 Bash 中，从仓库目录新建旁边的分卷目录。分卷合计约 20.59 GB。请为分卷、合并后的归档、Docker 构建和生成的 `image.tar` 预留空间。

```bash
PARTS_DIR="$(dirname "$PWD")/P123-Transfer-parts"
mkdir -p "$PARTS_DIR"
```

登录 GitHub 后，在 [Release 的 Assets 区](https://github.com/naiyisiji/CARLA-Driving-School/releases/tag/transfer-20261121-023504) 下载 `artifacts-rootfs.tar.gz.part-000` 到 `artifacts-rootfs.tar.gz.part-009`，放进这个分卷目录。也可以用 GitHub CLI 下载全部分卷。若尚未在 CLI 中登录，请先执行第 1 步中的登录命令。

```bash
gh release download transfer-20261121-023504 \
  --repo naiyisiji/CARLA-Driving-School \
  --pattern 'artifacts-rootfs.tar.gz.part-*' \
  --dir "$PARTS_DIR" --skip-existing
```

从仓库目录执行以下命令。它先校验每个分卷，再按编号合并，最后检查整包 SHA-256、gzip/TAR 和必需文件。看到 `P123_BUNDLE_VERIFIED` 后进入部署步骤。若某一段校验失败，把该段移出分卷目录后重新下载。

```bash
(
  set -e
  REPO_DIR="$PWD"
  PARTS_DIR="$(dirname "$REPO_DIR")/P123-Transfer-parts"
  (cd "$PARTS_DIR" && sha256sum --check --strict "$REPO_DIR/PART_SHA256SUMS")
  ARCHIVE_TMP="$(mktemp ./artifacts-rootfs.tar.gz.XXXXXX)"
  trap 'rm -f -- "$ARCHIVE_TMP"' EXIT
  cat "$PARTS_DIR"/artifacts-rootfs.tar.gz.part-{000..009} > "$ARCHIVE_TMP"
  mv -- "$ARCHIVE_TMP" artifacts-rootfs.tar.gz
  python3 verify_bundle.py
)
```

### 3. 构建 Docker 镜像

接收机使用 Ubuntu 20.04 x86_64，配备兼容的 NVIDIA GPU 和驱动、Docker Engine、NVIDIA Container Toolkit，以及用于视觉验收的 X11 会话。用有 Docker 权限的普通用户运行，构建期间保持 Ubuntu 镜像仓库、APT 和 Conda 软件源可访问。脚本会在容器里建立 Conda 环境并恢复 CARLA。

```bash
nvidia-smi &&
  docker info &&
  docker run --rm --gpus all ubuntu:20.04 nvidia-smi &&
  bash build-image.sh
```

构建成功会输出 `P123_IMAGE_BUILD_OK`，并生成 `image.tar` 和 `image.tar.sha256`。如需在另一台兼容主机加载已构建镜像，将这两个文件与 `load-image.sh` 放在同一目录，然后运行 `bash load-image.sh`。

### 4. 启动 CARLA、运行场景并收集结果

在同一个 X11 会话中打开两个终端，都进入仓库目录。确认 `DISPLAY` 已设置，当前用户能读取 `${XAUTHORITY:-$HOME/.Xauthority}`。在终端 A 启动服务并保持运行。

```bash
bash run-server.sh
```

服务启动后，在终端 B 打开客户端容器。Shell 会自动激活 `carla0916`，场景脚本使用 `127.0.0.1:2000` 连接 CARLA。场景源码、配置和校准保留在容器内 `/home/nasky/carla_project`。

```bash
bash run-shell.sh
```

在客户端容器中检查 CARLA 连接。成功时会打印服务端版本和当前地图。

```bash
python -c 'import carla; client = carla.Client("127.0.0.1", 2000); client.set_timeout(10.0); print(client.get_server_version(), client.get_world().get_map().name)'
```

在同一个客户端容器中依次运行以下场景。加载新场景会替换当前 CARLA 世界。

#### P01 雨天场景

检查随包提供的校准，加载场景，再打开雨幕预览。按程序提示用 `1`、`2` 或 `3` 选择预览档位，在确认雨幕可见后按 Enter。

```bash
(
  set -e
  cd /home/nasky/carla_project/p01_rain_showcase
  source ./showcase_paths.sh
  RAIN_CAL=/home/nasky/carla_project/p01_rain_demo/runs/calibration_v2_20261020_141551_162927718/calibration.json
  python -m p01_rain check-calibration --project "$RAIN_BASE" --scenario "$RAIN_SCENARIO" \
    --calibration "$RAIN_CAL" --vehicle vehicle.nissan.patrol_2021
  python -m p01_rain.showcase load --project "$RAIN_BASE" --scenario "$RAIN_SCENARIO" \
    --host 127.0.0.1 --port 2000 --replace-world
  python -m p01_rain.showcase preview --project "$RAIN_BASE" --scenario "$RAIN_SCENARIO" \
    --visuals "$SHOWCASE_VISUALS" --vehicle vehicle.nissan.patrol_2021 --host 127.0.0.1 --port 2000 \
    --out "$PWD/runs/preview_world_rain_$(date +%Y%m%d_%H%M%S_%N)"
)
```

#### P02/P03

```bash
cd /home/nasky/carla_project/P02_P03_Continuous_v2.0.0 &&
  python p23.py test &&
  python p23.py run-all --replace-world
```

#### P04

`run-all` 依次运行城镇与城市的四个晴雨场景，然后运行 `p01-snow`。

```bash
cd /home/nasky/carla_project/P04_P01Snow_Continuous_v1.0.0 &&
  python p04.py test &&
  python p04.py run-all --replace-world --no-display
```

在目标 GPU 主机上检查 RGB 出帧、P01 雨幕和标牌、P02/P03 连续课程及 P04 场景和录像。P01 的更多命令见容器内 `/home/nasky/carla_project/p01_rain_showcase/docs/README_ZH.md`。

在客户端执行 `exit` 后，在宿主机的仓库目录收集结果。收集脚本输出 `P123_RESULTS_DIR`，成功复制后清理已退出的客户端容器。

```bash
bash collect-results.sh p123-client "$HOME/P123_results"
```

## English

This repository provides the Docker deployment scripts, dependency manifests, Miniforge installer, and Python wheels for CARLA Driving School P01–P04. The 10 assets in [Release `transfer-20261121-023504`](https://github.com/naiyisiji/CARLA-Driving-School/releases/tag/transfer-20261121-023504) contain CARLA 0.9.16, the scenario source, and cooked assets.

This is a private repository. Sign in to a GitHub account with access to view the repository, download the code ZIP, or retrieve release assets. Invited collaborators must first accept their invitation.

### 1. Download the deployment code

Sign in to GitHub in a browser, [download the code ZIP](https://github.com/naiyisiji/CARLA-Driving-School/archive/refs/heads/main.zip), and open the extracted directory containing `verify_bundle.py`. You can also sign in to the same account with GitHub CLI and clone the repository.

```bash
gh auth login --hostname github.com --git-protocol https
gh repo clone naiyisiji/CARLA-Driving-School
cd CARLA-Driving-School
```

### 2. Download, verify, and join the archive parts

From the repository directory in Bash on Ubuntu, create a sibling directory for the parts. The parts total about 20.59 GB. Allow disk space for the parts, the joined archive, the Docker build, and the generated `image.tar`.

```bash
PARTS_DIR="$(dirname "$PWD")/P123-Transfer-parts"
mkdir -p "$PARTS_DIR"
```

After signing in to GitHub, download `artifacts-rootfs.tar.gz.part-000` through `artifacts-rootfs.tar.gz.part-009` from the [release assets](https://github.com/naiyisiji/CARLA-Driving-School/releases/tag/transfer-20261121-023504) into the parts directory. You can also download all parts with GitHub CLI. If you have yet to sign in through the CLI, use the login command in step 1 first.

```bash
gh release download transfer-20261121-023504 \
  --repo naiyisiji/CARLA-Driving-School \
  --pattern 'artifacts-rootfs.tar.gz.part-*' \
  --dir "$PARTS_DIR" --skip-existing
```

Run the commands below from the repository directory. They check each part, join the parts in numeric order, and verify the joined archive's SHA-256, gzip/TAR integrity, and required files. Continue to deployment when the verifier prints `P123_BUNDLE_VERIFIED`. If a part fails the checksum, move it out of the parts directory and download it again.

```bash
(
  set -e
  REPO_DIR="$PWD"
  PARTS_DIR="$(dirname "$REPO_DIR")/P123-Transfer-parts"
  (cd "$PARTS_DIR" && sha256sum --check --strict "$REPO_DIR/PART_SHA256SUMS")
  ARCHIVE_TMP="$(mktemp ./artifacts-rootfs.tar.gz.XXXXXX)"
  trap 'rm -f -- "$ARCHIVE_TMP"' EXIT
  cat "$PARTS_DIR"/artifacts-rootfs.tar.gz.part-{000..009} > "$ARCHIVE_TMP"
  mv -- "$ARCHIVE_TMP" artifacts-rootfs.tar.gz
  python3 verify_bundle.py
)
```

### 3. Build the Docker image

Use an Ubuntu 20.04 x86_64 host with a compatible NVIDIA GPU and driver, Docker Engine, NVIDIA Container Toolkit, and an X11 session for visual validation. Run as a regular user with Docker access. Keep the Ubuntu image registry, APT repositories, and Conda package URLs reachable during the build. The script creates the Conda environment and restores CARLA inside the container.

```bash
nvidia-smi &&
  docker info &&
  docker run --rm --gpus all ubuntu:20.04 nvidia-smi &&
  bash build-image.sh
```

A successful build prints `P123_IMAGE_BUILD_OK` and writes `image.tar` and `image.tar.sha256`. To load a saved image on another compatible host, place both files next to `load-image.sh` and run `bash load-image.sh`.

### 4. Start CARLA, run the scenarios, and collect results

Open two terminals in the same X11 session and change to the repository directory in both. Make sure `DISPLAY` is set and your user can read `${XAUTHORITY:-$HOME/.Xauthority}`. Start the server in terminal A and leave it running.

```bash
bash run-server.sh
```

After the server starts, open the client container in terminal B. The shell activates `carla0916`, and the scenario scripts connect to CARLA at `127.0.0.1:2000`. The scenario source, configuration, and calibration files are under `/home/nasky/carla_project` inside the container.

```bash
bash run-shell.sh
```

Check the CARLA connection from the client container. The command prints the server version and current map on success.

```bash
python -c 'import carla; client = carla.Client("127.0.0.1", 2000); client.set_timeout(10.0); print(client.get_server_version(), client.get_world().get_map().name)'
```

Run the commands below in the same client container, one scenario suite at a time. Loading a scenario replaces the current CARLA world.

#### P01 rain showcase

Check the bundled calibration, load the scenario, and open the rain preview. Follow the prompt to choose a preview level with `1`, `2`, or `3`. Press Enter once you have confirmed the rain is visible.

```bash
(
  set -e
  cd /home/nasky/carla_project/p01_rain_showcase
  source ./showcase_paths.sh
  RAIN_CAL=/home/nasky/carla_project/p01_rain_demo/runs/calibration_v2_20261020_141551_162927718/calibration.json
  python -m p01_rain check-calibration --project "$RAIN_BASE" --scenario "$RAIN_SCENARIO" \
    --calibration "$RAIN_CAL" --vehicle vehicle.nissan.patrol_2021
  python -m p01_rain.showcase load --project "$RAIN_BASE" --scenario "$RAIN_SCENARIO" \
    --host 127.0.0.1 --port 2000 --replace-world
  python -m p01_rain.showcase preview --project "$RAIN_BASE" --scenario "$RAIN_SCENARIO" \
    --visuals "$SHOWCASE_VISUALS" --vehicle vehicle.nissan.patrol_2021 --host 127.0.0.1 --port 2000 \
    --out "$PWD/runs/preview_world_rain_$(date +%Y%m%d_%H%M%S_%N)"
)
```

#### P02/P03

```bash
cd /home/nasky/carla_project/P02_P03_Continuous_v2.0.0 &&
  python p23.py test &&
  python p23.py run-all --replace-world
```

#### P04

`run-all` runs the four sunny and rainy town and city scenarios, followed by `p01-snow`.

```bash
cd /home/nasky/carla_project/P04_P01Snow_Continuous_v1.0.0 &&
  python p04.py test &&
  python p04.py run-all --replace-world --no-display
```

On the target GPU host, check RGB frames, P01 rain and signs, the P02/P03 continuous courses, and the P04 scenarios and recordings. Further P01 commands are documented in `/home/nasky/carla_project/p01_rain_showcase/docs/README_ZH.md` inside the container.

After running `exit` in the client shell, collect the results from the repository directory on the host. The script prints `P123_RESULTS_DIR` and removes the stopped client container after the copy succeeds.

```bash
bash collect-results.sh p123-client "$HOME/P123_results"
```
