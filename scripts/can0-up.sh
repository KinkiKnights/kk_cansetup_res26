#!/bin/bash
# Bring up SocketCAN interface (wait for kernel driver / can0 netdev).
set -euo pipefail

# shellcheck disable=SC1091
[[ -f /etc/default/kk-can ]] && source /etc/default/kk-can

INTERFACE="${CAN_INTERFACE:-can0}"
BITRATE="${CAN_BITRATE:-1000000}"
MAX_WAIT_SEC="${CAN_MAX_WAIT_SEC:-60}"

for ((i = 1; i <= MAX_WAIT_SEC; i++)); do
  if ip link show "${INTERFACE}" &>/dev/null; then
    if ip link show "${INTERFACE}" | grep -q "UP"; then
      exit 0
    fi
    /sbin/ip link set "${INTERFACE}" down 2>/dev/null || true
    /sbin/ip link set "${INTERFACE}" up type can bitrate "${BITRATE}"
    echo "CAN interface ${INTERFACE} is UP (bitrate=${BITRATE})"
    exit 0
  fi
  sleep 1
done

echo "ERROR: ${INTERFACE} not found after ${MAX_WAIT_SEC}s (check Device Tree overlay / wiring)" >&2
exit 1
