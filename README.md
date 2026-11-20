# P123 CARLA P01–P04 环境交付包

此仓库保存 Ubuntu 原机导出的依赖清单、安装器、wheel 和 Docker 部署脚本。CARLA 0.9.16 与 P01–P04 场景随 `transfer-20261121-023504` Release 分卷交付。

## 下载并校验归档

克隆仓库并进入仓库目录。使用已登录的 GitHub CLI 下载分卷，或从对应 Release 下载全部 10 个分卷到旁边的 `P123-Transfer-parts` 目录。

```bash
REPO_DIR="$PWD"
PARTS_DIR="$(dirname "$REPO_DIR")/P123-Transfer-parts"
mkdir -p "$PARTS_DIR"
gh release download transfer-20261121-023504 \
  --repo naiyisiji/P123-Transfer \
  --pattern 'artifacts-rootfs.tar.gz.part-*' \
  --dir "$PARTS_DIR"

(cd "$PARTS_DIR" && sha256sum -c "$REPO_DIR/PART_SHA256SUMS") &&
  cat "$PARTS_DIR"/artifacts-rootfs.tar.gz.part-{000,001,002,003,004,005,006,007,008,009} > artifacts-rootfs.tar.gz &&
  python3 verify_bundle.py
```

`P123_BUNDLE_VERIFIED` 表示分卷恢复后的完整交付包通过了校验。

## 在接收机部署

使用配有 NVIDIA 驱动、Docker 和 NVIDIA Container Toolkit 的 Ubuntu 20.04 x86_64 主机。构建时需能访问导出清单中的 apt 与 Conda 软件源。

```bash
docker run --rm --gpus all ubuntu:20.04 nvidia-smi &&
  bash build-image.sh
```

在 X11 会话中打开两个终端，分别运行 `bash run-server.sh` 和 `bash run-shell.sh`。在客户端容器中按顺序验收 CARLA RGB、P01 雨效、P02/P03 连续课程和 P04 场景。场景和校准保留在容器内的原 `/home/nasky/` 路径。
