# ── Stage 1: CPU-only (default) ─────────────────────────────────────────────
FROM python:3.14.10-slim-bookworm@sha256:59f6892d5620527923071f2ae8c374f90a9208728b70ff6e72e80d75ae2dc8ff AS builder

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    STREAMLIT_SERVER_HEADLESS=true \
    STREAMLIT_SERVER_PORT=7860 \
    STREAMLIT_SERVER_ADDRESS=0.0.0.0 \
    STREAMLIT_BROWSER_GATHER_USAGE_STATS=false \
    POETRY_VERSION=2.5.3 \
    POETRY_HOME="/opt/poetry" \
    POETRY_VIRTUALENVS_IN_PROJECT=true \
    POETRY_NO_INTERACTION=1

ENV PATH="$POETRY_HOME/bin:$PATH"
# Install Poetry into an isolated location
RUN pip install --no-cache-dir "poetry==$POETRY_VERSION"

WORKDIR /app

# Copy only dependency files first to leverage Docker layer caching
COPY pyproject.toml poetry.lock ./
# Install production dependencies into /app/.venv using BuildKit cache
RUN --mount=type=cache,target=/root/.cache/pypoetry \
    poetry install --only main,gui --no-root

# --- Stage 2: Runtime ---
FROM python:3.14.10-slim-bookworm@sha256:59f6892d5620527923071f2ae8c374f90a9208728b70ff6e72e80d75ae2dc8ff AS cpugui
ENV VIRTUAL_ENV="/app/.venv" \
    PATH="/app/.venv/bin:$PATH" \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1 \
    libglib2.0-0 \
    libsm6 \
    libxext6 \
    tini \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy the pre-built virtual environment from the builder stage
COPY --from=builder /app/.venv /app/.venv

# Copy the app here into the container at /app.
COPY . /app

EXPOSE 7860

HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
  CMD curl -fsS http://127.0.0.1:7860/_stcore/health || exit 1

ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["fibermorph-gui"]


# ── Stage 2: GPU (adds CUDA + SAM2) ─────────────────────────────────────────
#FROM nvidia/cuda:12.1.1-cudnn8-runtime-ubuntu22.04 AS gpu
#
#ENV DEBIAN_FRONTEND=noninteractive \
#    PYTHONDONTWRITEBYTECODE=1 \
#    PYTHONUNBUFFERED=1 \
#    PIP_NO_CACHE_DIR=1 \
#    PIP_DISABLE_PIP_VERSION_CHECK=1 \
#    STREAMLIT_SERVER_HEADLESS=true \
#    STREAMLIT_SERVER_PORT=7860 \
#    STREAMLIT_SERVER_ADDRESS=0.0.0.0 \
#    STREAMLIT_BROWSER_GATHER_USAGE_STATS=false
#
#RUN apt-get update && apt-get install -y --no-install-recommends \
#    python3.11 \
#    python3.11-venv \
#    python3-pip \
#    libgl1 \
#    libglib2.0-0 \
#    libsm6 \
#    libxext6 \
#    tini \
#    curl \
#    git \
#    && rm -rf /var/lib/apt/lists/*
#
#RUN useradd -m -u 1000 user
#USER user
#ENV HOME=/home/user \
#    PATH=/home/user/.local/bin:$PATH
#WORKDIR $HOME/app
#
#COPY --chown=user . $HOME/app
#
#RUN python3.11 -m pip install --upgrade pip && \
#    python3.11 -m pip install ".[gui]" && \
#    python3.11 -m pip install torch --index-url https://download.pytorch.org/whl/cu121 && \
#    python3.11 -m pip install git+https://github.com/facebookresearch/segment-anything-2
#
#EXPOSE 7860
#
#HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
#  CMD curl -fsS http://127.0.0.1:7860/_stcore/health || exit 1
#
#ENTRYPOINT ["/usr/bin/tini", "--"]
#CMD ["fibermorph-gui"]
