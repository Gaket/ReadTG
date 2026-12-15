# syntax=docker/dockerfile:1
# Telegram reader MCP in a container. See "Run with Docker" in README.md.

FROM rust:1-slim-trixie AS build
WORKDIR /src
COPY Cargo.toml Cargo.lock ./
COPY src ./src
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/src/target \
    cargo build --release --locked \
    && install -m 0755 target/release/telegram-reader-mcp /usr/local/bin/telegram-reader-mcp

FROM debian:trixie-slim
# The state directory and its files must be owned by the user the server runs
# as. Build with your own IDs (--build-arg UID="$(id -u)" --build-arg GID="$(id -g)")
# to reuse a state directory from the host.
ARG UID=10001
ARG GID=10001
RUN groupadd --gid "$GID" readtg \
    && useradd --uid "$UID" --gid "$GID" --no-create-home --home-dir /nonexistent \
        --shell /usr/sbin/nologin readtg \
    && install -d -m 0700 -o "$UID" -g "$GID" /data
COPY --from=build /usr/local/bin/telegram-reader-mcp /usr/local/bin/telegram-reader-mcp
COPY docker/healthcheck.sh /usr/local/bin/readtg-healthcheck
COPY docker/entrypoint.sh /usr/local/bin/readtg-entrypoint

# Chat access stays closed unless TELEGRAM_ALLOWED_CHATS is set at run time
# (a chat ID list, or `all`), directly or through TELEGRAM_ENV_FILE. The
# server still binds only to 127.0.0.1.
ENV TELEGRAM_READER_DIR=/data \
    TELEGRAM_ALLOWED_CHATS=closed
USER ${UID}:${GID}
VOLUME ["/data"]
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD ["readtg-healthcheck"]
ENTRYPOINT ["readtg-entrypoint"]
CMD ["serve"]
