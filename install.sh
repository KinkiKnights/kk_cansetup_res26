#!/bin/bash
#
# install.sh — MCP25625/MCP2515 + SocketCAN + ros2_socketcan (ROS 2 Jazzy)
#
# Usage (from cloned repo):
#   sudo ./install.sh
#   sudo CAN_BITRATE=250000 CAN_INTERRUPT_GPIO=25 ./install.sh
#
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root: sudo $0" >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

INSTALL_USER="${INSTALL_USER:-kk}"
ROS_DISTRO="${ROS_DISTRO:-jazzy}"
WORKSPACE="${WORKSPACE:-/home/${INSTALL_USER}/kk_ws}"
CONFIG_TXT="${CONFIG_TXT:-/boot/firmware/config.txt}"

CAN_INTERFACE="${CAN_INTERFACE:-can0}"
CAN_BITRATE="${CAN_BITRATE:-1000000}"
CAN_OSCILLATOR_HZ="${CAN_OSCILLATOR_HZ:-16000000}"
CAN_INTERRUPT_GPIO="${CAN_INTERRUPT_GPIO:-24}"
DT_OVERLAY="${DT_OVERLAY:-mcp2515-can0}"

echo "=== KK CAN + ROS2 setup ==="
echo "  repo=${REPO_ROOT}"
echo "  user=${INSTALL_USER}  ros=${ROS_DISTRO}  ws=${WORKSPACE}"
echo "  can=${CAN_INTERFACE}  bitrate=${CAN_BITRATE}  osc=${CAN_OSCILLATOR_HZ}  int=${CAN_INTERRUPT_GPIO}"

# --- 1. Packages ---
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq \
  build-essential \
  cmake \
  can-utils \
  "ros-${ROS_DISTRO}-ros2-socketcan" \
  "ros-${ROS_DISTRO}-can-msgs" \
  python3-colcon-common-extensions

usermod -aG dialout,spi,gpio "${INSTALL_USER}" 2>/dev/null || usermod -aG dialout "${INSTALL_USER}" || true

# --- 2. Device Tree overlay ---
OVERLAY_LINE="dtoverlay=${DT_OVERLAY},oscillator=${CAN_OSCILLATOR_HZ},interrupt=${CAN_INTERRUPT_GPIO}"
MARKER="# kk-can-mcp25625"

[[ -f "${CONFIG_TXT}" ]] || { echo "ERROR: ${CONFIG_TXT} not found" >&2; exit 1; }

if ! grep -qF "${MARKER}" "${CONFIG_TXT}"; then
  {
    echo ""
    echo "${MARKER}"
    echo "dtparam=spi=on"
    echo "${OVERLAY_LINE}"
  } >> "${CONFIG_TXT}"
  echo "Added Device Tree overlay to ${CONFIG_TXT}"
elif ! grep -qF "${OVERLAY_LINE}" "${CONFIG_TXT}"; then
  echo "WARNING: ${MARKER} exists but overlay differs; edit manually: ${OVERLAY_LINE}" >&2
else
  echo "Device Tree overlay already configured"
fi

# --- 3. /etc/default/kk-can ---
cat > /etc/default/kk-can <<EOF
CAN_INTERFACE=${CAN_INTERFACE}
CAN_BITRATE=${CAN_BITRATE}
CAN_OSCILLATOR_HZ=${CAN_OSCILLATOR_HZ}
CAN_INTERRUPT_GPIO=${CAN_INTERRUPT_GPIO}
DT_OVERLAY=${DT_OVERLAY}
ROS_DISTRO=${ROS_DISTRO}
KK_WS=${WORKSPACE}
EOF

# --- 4. Helper scripts ---
install -m 0755 "${REPO_ROOT}/scripts/can0-up.sh" /usr/local/sbin/can0-up.sh
install -m 0755 "${REPO_ROOT}/scripts/kk-can-ros-launch.sh" /usr/local/sbin/kk-can-ros-launch.sh

# --- 5. systemd units ---
install -m 0644 "${REPO_ROOT}/systemd/can0-setup.service" /etc/systemd/system/can0-setup.service
sed -e "s|@INSTALL_USER@|${INSTALL_USER}|g" -e "s|@WORKSPACE@|${WORKSPACE}|g" \
  "${REPO_ROOT}/systemd/kk-can-ros.service.in" > /etc/systemd/system/kk-can-ros.service

# --- 6. ROS 2 workspace: kk_can_bringup ---
PKG="${WORKSPACE}/src/kk_can_bringup"
mkdir -p "${PKG}"
rsync -a --delete "${REPO_ROOT}/ros2/kk_can_bringup/" "${PKG}/"

cat > "${PKG}/config/can_params.env" <<CANENV
CAN_INTERFACE=${CAN_INTERFACE}
CAN_BITRATE=${CAN_BITRATE}
CAN_OSCILLATOR_HZ=${CAN_OSCILLATOR_HZ}
CAN_INTERRUPT_GPIO=${CAN_INTERRUPT_GPIO}
CANENV

chown -R "${INSTALL_USER}:${INSTALL_USER}" "${WORKSPACE}"
sudo -u "${INSTALL_USER}" bash -lc "
  source /opt/ros/${ROS_DISTRO}/setup.bash
  cd '${WORKSPACE}'
  colcon build --symlink-install --packages-select kk_can_bringup
"

# --- 7. .bashrc ---
BASHRC="/home/${INSTALL_USER}/.bashrc"
if ! grep -qF "kk-can ROS 2 environment" "${BASHRC}" 2>/dev/null; then
  cat >> "${BASHRC}" <<BASHRC

# kk-can ROS 2 environment
source /opt/ros/${ROS_DISTRO}/setup.bash
source ${WORKSPACE}/install/setup.bash 2>/dev/null || true
BASHRC
fi

# --- 8. Enable & start ---
systemctl daemon-reload
systemctl enable can0-setup.service kk-can-ros.service
modprobe mcp251x 2>/dev/null || true
systemctl start can0-setup.service 2>/dev/null || true
systemctl start kk-can-ros.service 2>/dev/null || true

echo ""
echo "=== Setup complete ==="
echo "  Package: ros-${ROS_DISTRO}-ros2-socketcan"
echo "  Workspace: ${WORKSPACE}"
echo "  Services:  can0-setup.service, kk-can-ros.service"
echo ""
echo "Verify:"
echo "  ip link show ${CAN_INTERFACE}"
echo "  systemctl status can0-setup kk-can-ros"
echo "  ros2 topic list   # expect /from_can_bus /to_can_bus"
echo ""
if ! ip link show "${CAN_INTERFACE}" &>/dev/null; then
  echo "Reboot once for Device Tree overlay, then services start automatically:"
  echo "  sudo reboot"
fi
