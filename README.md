# kk_cansetup_res26

MCP25625/MCP2515 (SPI) + Linux SocketCAN + [ros2_socketcan](https://github.com/autowarefoundation/ros2_socketcan) のセットアップ一式（ROS 2 Jazzy）。

## リポジトリ構成

| パス | 内容 |
|------|------|
| `install.sh` | メインインストーラ（要 root） |
| `bootstrap.sh` | クローン＋インストール（ワンライナー用） |
| `scripts/` | `can0-up.sh`, `kk-can-ros-launch.sh` |
| `systemd/` | `can0-setup.service`, `kk-can-ros.service.in` |
| `etc/kk-can.defaults` | `/etc/default/kk-can` の参考テンプレート |
| `ros2/kk_can_bringup/` | ROS 2 bringup パッケージ |

## ワンライナー（推奨）

SSH 鍵が GitHub に登録済みの場合:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/KinkiKnights/kk_cansetup_res26/main/bootstrap.sh)"
```

HTTPS でクローンする場合:

```bash
KK_CAN_REPO=https://github.com/KinkiKnights/kk_cansetup_res26.git bash -c "$(curl -fsSL https://raw.githubusercontent.com/KinkiKnights/kk_cansetup_res26/main/bootstrap.sh)"
```

オプション付き（ビットレート・INT GPIO など）:

```bash
sudo CAN_BITRATE=250000 CAN_INTERRUPT_GPIO=25 bash -c "$(curl -fsSL https://raw.githubusercontent.com/KinkiKnights/kk_cansetup_res26/main/bootstrap.sh)"
```

※ `bootstrap.sh` はリポジトリを `/tmp/kk_cansetup_res26` にクローンし、`install.sh` を root で実行します。

## 手動インストール

```bash
git clone git@github.com:KinkiKnights/kk_cansetup_res26.git
cd kk_cansetup_res26
sudo ./install.sh
```

## 環境変数

| 変数 | 既定値 | 説明 |
|------|--------|------|
| `INSTALL_USER` | `kk` | ROS を動かすユーザー |
| `ROS_DISTRO` | `jazzy` | ROS 2 ディストリビューション |
| `WORKSPACE` | `/home/kk/kk_ws` | colcon ワークスペース |
| `CAN_BITRATE` | `1000000` | CAN ビットレート |
| `CAN_INTERRUPT_GPIO` | `24` | MCP2515 INT ピン (BCM) |
| `CAN_OSCILLATOR_HZ` | `16000000` | 水晶振動子 (Hz) |

## 動作確認

```bash
ip link show can0
systemctl status can0-setup kk-can-ros
ros2 topic list   # /from_can_bus, /to_can_bus
```

Device Tree 反映後に `can0` が出ない場合は一度再起動してください。
