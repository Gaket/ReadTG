#!/bin/bash
# Healthy when the MCP endpoint answers an unauthenticated request with 401.
# No token is sent, and no Telegram request is made.
set -u
port="${TELEGRAM_MCP_PORT:-8173}"
exec 3<>"/dev/tcp/127.0.0.1/$port" || exit 1
printf 'GET /mcp HTTP/1.1\r\nHost: 127.0.0.1:%s\r\nConnection: close\r\n\r\n' "$port" >&3
IFS= read -r -t 5 status <&3 || exit 1
case "$status" in
  "HTTP/1.1 401"*) exit 0 ;;
  *) exit 1 ;;
esac
