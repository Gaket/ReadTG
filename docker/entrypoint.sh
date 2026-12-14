#!/bin/bash
# Start telegram-reader-mcp, first loading settings from TELEGRAM_ENV_FILE if set.
#
# Docker reads --env-file and Compose env_file only when it creates the
# container. A file mounted into the container and named by TELEGRAM_ENV_FILE
# is read on every start instead, so a tool that rewrites the chat allowlist
# only needs to stop and start the container.
#
# The file holds KEY=VALUE lines without quotes, like a Docker env file. Blank
# lines and lines starting with # are skipped. Only TELEGRAM_API_ID and
# TELEGRAM_ALLOWED_CHATS are accepted; values in the file replace the
# container's. A missing or unreadable file stops the container from starting.
set -euo pipefail

if [ -n "${TELEGRAM_ENV_FILE:-}" ]; then
  if [ ! -r "$TELEGRAM_ENV_FILE" ]; then
    echo "readtg-entrypoint: cannot read TELEGRAM_ENV_FILE ($TELEGRAM_ENV_FILE)." >&2
    exit 1
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      '' | '#'*) continue ;;
    esac
    key="${line%%=*}"
    case "$key" in
      TELEGRAM_API_ID | TELEGRAM_ALLOWED_CHATS) export "$key=${line#*=}" ;;
      *)
        echo "readtg-entrypoint: unsupported line in TELEGRAM_ENV_FILE; only TELEGRAM_API_ID and TELEGRAM_ALLOWED_CHATS are accepted." >&2
        exit 1
        ;;
    esac
  done <"$TELEGRAM_ENV_FILE"
fi

exec telegram-reader-mcp "$@"
