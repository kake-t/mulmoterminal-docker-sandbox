FROM rust:1-bookworm AS rust
FROM node:24-bookworm AS tools
RUN npm install -g mulmoterminal@latest @openai/codex @anthropic-ai/claude-code && npm cache clean --force

# Refresh the release list independently of the cached npm layer.
ADD https://www.kernel.org/pub/software/scm/git/sha256sums.asc /tmp/git-sums
RUN --mount=from=rust,source=/usr/local/rustup,target=/opt/rustup \
    --mount=from=rust,source=/usr/local/cargo/bin,target=/opt/cargo-bin \
    set -eu; \
    export RUSTUP_HOME=/opt/rustup PATH="/opt/cargo-bin:$PATH"; \
    cd /tmp; \
    archive="$(awk '$2 ~ /^git-[0-9]+\.[0-9]+\.[0-9]+\.tar\.xz$/ {print $2}' git-sums | sort -V | tail -1)"; \
    test -n "$archive"; \
    curl -fsSLO "https://www.kernel.org/pub/software/scm/git/$archive"; \
    awk -v file="$archive" '$2 == file' git-sums | sha256sum -c -; \
    tar -xJf "$archive"; \
    cd "${archive%.tar.xz}"; \
    make -j4 prefix=/usr/local sysconfdir=/etc NO_GETTEXT=YesPlease NO_TCLTK=YesPlease install; \
    test "git-$(git version | cut -d' ' -f3).tar.xz" = "$archive"; \
    test -x "$(git --exec-path)/git-remote-https"

FROM scratch
COPY --from=tools /usr/local/ /usr/local/
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/
