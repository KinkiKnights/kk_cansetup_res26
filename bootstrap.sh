#!/bin/bash
# Download repo and run install.sh (no clone required on the host beforehand).
set -euo pipefail

REPO_URL="${KK_CAN_REPO:-git@github.com:KinkiKnights/kk_cansetup_res26.git}"
INSTALL_DIR="${KK_CAN_INSTALL_DIR:-/tmp/kk_cansetup_res26}"
BRANCH="${KK_CAN_BRANCH:-main}"

if ! command -v git >/dev/null 2>&1; then
  echo "git is required. Install with: sudo apt-get install -y git" >&2
  exit 1
fi

rm -rf "${INSTALL_DIR}"
git clone --depth 1 --branch "${BRANCH}" "${REPO_URL}" "${INSTALL_DIR}"

if [[ "${EUID}" -ne 0 ]]; then
  exec sudo -E "${INSTALL_DIR}/install.sh" "$@"
fi

exec "${INSTALL_DIR}/install.sh" "$@"
