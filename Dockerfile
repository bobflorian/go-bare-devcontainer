FROM mcr.microsoft.com/devcontainers/go:1.27-bookworm

# Pinned tool versions (bump deliberately)
ARG JUST_VERSION=1.60.0
ARG HADOLINT_VERSION=v2.17.0
ARG HADOLINT_SHA256_AMD64=f6b18723466c74b16396a3d9a7018a7822592978a7246ddb6f4e2de1357706b3
ARG HADOLINT_SHA256_ARM64=10253e832d05a2a0abeae267260d2b046517b7e6249340f55672b6eb300f6ecf
ARG UV_VERSION=0.14.0

# Fail a RUN if any command in a pipe (e.g. curl | bash) fails
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Install essential system tools as root
RUN apt-get update && export DEBIAN_FRONTEND=noninteractive \
    && apt-get -y install --no-install-recommends \
        curl \
        git \
        ripgrep \
        jq \
        make \
        bash-completion \
        wget \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js 24 LTS (for Claude Code); use the npm it ships with
RUN curl -fsSL https://deb.nodesource.com/setup_24.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

# Install Claude Code globally for the user
RUN npm install -g @anthropic-ai/claude-code

# Install just command runner
RUN curl --proto '=https' --tlsv1.2 -sSf https://just.systems/install.sh | bash -s -- --tag "${JUST_VERSION}" --to /usr/local/bin

# Install hadolint for Dockerfile linting
RUN case "$(dpkg --print-architecture)" in \
        amd64) arch=x86_64; sum="${HADOLINT_SHA256_AMD64}" ;; \
        arm64) arch=arm64;  sum="${HADOLINT_SHA256_ARM64}" ;; \
        *) echo "unsupported architecture" >&2; exit 1 ;; \
    esac \
    && curl -fsSL -o /usr/local/bin/hadolint "https://github.com/hadolint/hadolint/releases/download/${HADOLINT_VERSION}/hadolint-linux-${arch}" \
    && echo "${sum}  /usr/local/bin/hadolint" | sha256sum -c - \
    && chmod +x /usr/local/bin/hadolint

# Install Go tools as root (they go to /go/bin which is accessible to all users)
RUN go install -v golang.org/x/tools/gopls@v0.25.0 \
    && go install -v github.com/go-delve/delve/cmd/dlv@v1.28.0 \
    && go install -v github.com/golangci/golangci-lint/v2/cmd/golangci-lint@v2.16.0 \
    && go install -v github.com/air-verse/air@v1.68.0 \
    && go install -v mvdan.cc/gofumpt@v0.12.0 \
    && go install -v golang.org/x/tools/cmd/goimports@v0.54.0 \
    && go install -v github.com/segmentio/golines@v0.13.0 \
    && go install -v github.com/sonatype-nexus-community/nancy/v2@v2.1.1 \
    && go install -v golang.org/x/vuln/cmd/govulncheck@v1.11.0

# Set Go environment
ENV GO111MODULE=on \
    GOPROXY=https://proxy.golang.org,direct \
    GOPRIVATE=github.com/your-org/* \
    CGO_ENABLED=1

# Switch to vscode user for Python setup
USER vscode

# Install uv as vscode user
RUN curl -LsSf "https://astral.sh/uv/${UV_VERSION}/install.sh" | sh

# Add uv to PATH for vscode user
ENV PATH="/home/vscode/.local/bin:${PATH}"

# Install Python and pre-commit as vscode user
RUN uv python install 3.13.3 \
    && uv venv /home/vscode/.venv --python 3.13.3 \
    && uv pip install --python /home/vscode/.venv pre-commit

# Add Python venv to PATH
ENV PATH="/home/vscode/.venv/bin:${PATH}"

WORKDIR /app
