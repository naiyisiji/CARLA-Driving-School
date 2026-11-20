FROM ubuntu:20.04
ARG DEBIAN_FRONTEND=noninteractive
ARG P123_UID=1000
ARG P123_GID=1000
SHELL ["/bin/bash","-o","pipefail","-c"]

COPY . /tmp/p123/
RUN cd /tmp/p123 && sha256sum --strict -c BUNDLE_SHA256SUMS && sha256sum --strict -c miniforge.sha256
RUN apt-get update && \
    xargs -r -a /tmp/p123/apt-runtime-packages.txt apt-get install -y --no-install-recommends && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN if ! getent group "${P123_GID}" >/dev/null; then groupadd -g "${P123_GID}" nasky; fi && \
    useradd -m -u "${P123_UID}" -g "${P123_GID}" -s /bin/bash nasky
USER nasky
ENV HOME=/home/nasky
RUN bash /tmp/p123/Miniforge3-24.11.3-0-Linux-x86_64.sh -b -p /home/nasky/miniforge3 && \
    /home/nasky/miniforge3/bin/conda create -y -p /home/nasky/miniforge3/envs/carla0916 --file /tmp/p123/conda-linux-64-explicit.txt && \
    if [[ -s /tmp/p123/pip-requirements.txt ]]; then \
      /home/nasky/miniforge3/envs/carla0916/bin/python -m pip install --no-index --find-links=/tmp/p123/pip-wheelhouse --no-deps -r /tmp/p123/pip-requirements.txt; \
    fi
USER root
RUN /home/nasky/miniforge3/bin/python /tmp/p123/restore_rootfs.py && \
    chown -hR "${P123_UID}:${P123_GID}" /home/nasky && rm -rf /tmp/p123
USER nasky
ENV HOME=/home/nasky
ENV CARLA_ROOT=/home/nasky/simulators/CARLA_0.9.16
ENV CONDA_PREFIX=/home/nasky/miniforge3/envs/carla0916
ENV PATH=/home/nasky/miniforge3/envs/carla0916/bin:/home/nasky/miniforge3/bin:$PATH
ENV PYTHONUNBUFFERED=1
COPY --chown=${P123_UID}:${P123_GID} entrypoint.sh /usr/local/bin/p123-entrypoint
RUN /bin/bash /usr/local/bin/p123-entrypoint python -c 'import carla, numpy, pygame'
ENTRYPOINT ["/bin/bash", "/usr/local/bin/p123-entrypoint"]
CMD ["/bin/bash"]
