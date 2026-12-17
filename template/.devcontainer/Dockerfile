FROM jdxcode/mise:2026.10.4-debian@sha256:2fb7fa9a4120333531a8a70296d4ea152ffd3e7658dcf29ac75774a7d78dec24
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    gh openssh-client procps less xz-utils unzip zstd jq ripgrep \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --uid 1000 --shell /bin/bash dev \
    && install -d -m 700 -o dev -g dev /home/dev/.kit /home/dev/.kit/mise
ENV MISE_DATA_DIR=/home/dev/.kit/mise \
    MISE_CONFIG_DIR=/home/dev/.kit/config/mise \
    MISE_CACHE_DIR=/home/dev/.cache/mise \
    MISE_STATE_DIR=/home/dev/.kit/state/mise \
    PATH="/home/dev/.kit/mise/shims:${PATH}" \
    XDG_CONFIG_HOME=/home/dev/.kit/config \
    GH_CONFIG_DIR=/home/dev/.kit/config/gh \
    CODEX_HOME=/home/dev/.kit/codex \
    CLAUDE_CONFIG_DIR=/home/dev/.kit/claude \
    COPILOT_HOME=/home/dev/.kit/copilot \
    WRANGLER_SEND_METRICS=false
USER dev
