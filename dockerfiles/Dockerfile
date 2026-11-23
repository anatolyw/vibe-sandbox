FROM node:22-bookworm

# ---------- system packages ----------
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
        locales \
        zsh \
        git \
        curl \
        ca-certificates \
        openssh-client \
        less \
        vim-tiny \
        unzip \
        zip \
        build-essential \
        python3 \
        mc \
        fonts-noto-color-emoji \
        # Playwright / Xvfb deps \
        xvfb \
        libnss3 \
        libatk1.0-0 \
        libatk-bridge2.0-0 \
        libcups2 \
        libxcomposite1 \
        libxdamage1 \
        libxrandr2 \
        libgbm1 \
        libpango-1.0-0 \
        libcairo2 \
        libasound2 \
        libxshmfence1 \
        libx11-xcb1 \
        fonts-liberation \
        libdrm2 \
        libxkbcommon0 \
        libwayland-client0 \
        # a few extra ones that --with-deps usually pulls
        libgtk-3-0 \
        libdbus-1-3 \
        libxtst6 \
    && sed -i 's/# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen \
    && locale-gen \
    && rm -rf /var/lib/apt/lists/*

ENV LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8

# Make zsh the default shell for the node user
RUN chsh -s /bin/zsh node

# ---------- Playwright (as root) ----------
# Install system deps + browsers once, into a shared location
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright

RUN mkdir -p /ms-playwright \
 && npx -y playwright@1.64.1 install --with-deps chromium firefox webkit \
 && chmod -R 777 /ms-playwright

# (optional) also keep the classic cache location working
RUN mkdir -p /home/node/.cache \
 && ln -s /ms-playwright /home/node/.cache/ms-playwright \
 && chown -R node:node /home/node/.cache

# ---------- Playwright MCP ----------
# Dedicated browser revision for the pinned MCP release.
ARG PLAYWRIGHT_MCP_VERSION=0.0.86
ARG PLAYWRIGHT_MCP_BROWSER_VERSION=1.66.0-alpha-2026-11-18
RUN npm install -g "@playwright/mcp@${PLAYWRIGHT_MCP_VERSION}" \
 && npx -y "playwright@${PLAYWRIGHT_MCP_BROWSER_VERSION}" install chromium \
 && chmod -R 777 /ms-playwright

# ---------- SearXNG MCP ----------
ARG SEARXNG_MCP_VERSION=2.11.0
RUN npm install -g "mcp-searxng@${SEARXNG_MCP_VERSION}" 

# ---------- Ticket Tracker CLI/MCP (as root) ----------
RUN npm install -g vibe-ticket-tracker

# ---------- Copy Start script ----------
COPY ./start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

# -------------------
# USER-SPECIFIC
# -------------------
USER node
ENV HOME=/home/node \
    SHELL=/bin/zsh \
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright

WORKDIR /workspace
ENV npm_config_cache=/home/node/.npm

# Pre-create XDG base dirs as the node user
RUN mkdir -p \
      /home/node/.cache \
      /home/node/.config \
      /home/node/.local/share \
      /home/node/.local/state \
      /home/node/.local/bin

# ---------- uv + Graphify (code knowledge graph for agents) ----------
# Official package is graphifyy (double-y); CLI command is still `graphify`.
# Installed as a uv tool so it is always on PATH for any HOST_PROJECT_DIR mount.
# Requires Python 3.11.5+; uv manages its own interpreter.
# Extras:
#   mcp       – local graphify-mcp server
#   openai    – OpenAI-compatible backends (Hetzner, OpenAI, vLLM, …)
#   anthropic – Claude / ANTHROPIC_API_KEY backends
RUN curl -LsSf https://astral.sh/uv/install.sh | sh \
 && export PATH="/home/node/.local/bin:$PATH" \
 && uv tool install --python 3.12 "graphifyy[mcp,openai,anthropic]" \
 && graphify --version

# Ensure uv tool binaries are on PATH for interactive shells and non-login exec
ENV PATH="/home/node/.local/bin:$PATH"

# ---------- Agent CLIs ----------
RUN curl -fsSL https://opencode.ai/v2/install | bash

# ---------- Playwright env ----------
# For full/headful rendering via Xvfb
ENV DISPLAY=:99

CMD ["start.sh"]
