#!/bin/bash
set -euo pipefail

# shellcheck disable=SC1091
[[ -f /etc/default/kk-can ]] && source /etc/default/kk-can

ROS_DISTRO="${ROS_DISTRO:-jazzy}"
CAN_INTERFACE="${CAN_INTERFACE:-can0}"
WORKSPACE="${KK_WS:-/home/kk/kk_ws}"

# shellcheck source=/dev/null
source "/opt/ros/${ROS_DISTRO}/setup.bash"
# shellcheck source=/dev/null
source "${WORKSPACE}/install/setup.bash"

exec ros2 launch kk_can_bringup can_bridge.launch.xml "interface:=${CAN_INTERFACE}"
