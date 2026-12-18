FROM node:24-bookworm AS tools
RUN npm install -g mulmoterminal@latest @openai/codex @anthropic-ai/claude-code && npm cache clean --force
FROM scratch
COPY --from=tools /usr/local/ /usr/local/
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/
