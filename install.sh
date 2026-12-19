#!/bin/bash
set -e

INSTALL_DIR="/opt/windy-proxy"
REPO_URL="https://github.com/akor4eg/windy-proxy.git"

if [ "$EUID" -ne 0 ]; then
    echo "Please run as root (use sudo)"
    exit 1
fi

if [ ! -t 0 ]; then
    echo "This installer is interactive and needs a terminal."
    echo "Please run it as a script file instead of piping into bash -c:"
    echo ""
    echo "  curl -sSL -o /tmp/install-windy-proxy.sh https://raw.githubusercontent.com/akor4eg/windy-proxy/main/install.sh"
    echo "  sudo bash /tmp/install-windy-proxy.sh"
    echo ""
    exit 1
fi

echo "=== Windy Cam Proxy installer ==="

# Detect if we are inside the cloned repo
if [ -f "windy_dahua_proxy/server.py" ]; then
    echo "Using current directory as source..."
    SOURCE_DIR="$(pwd)"
else
    echo "Cloning repository..."
    apt-get update
    apt-get install -y git
    if [ -d "$INSTALL_DIR" ]; then
        rm -rf "$INSTALL_DIR"
    fi
    git clone "$REPO_URL" "$INSTALL_DIR"
    SOURCE_DIR="$INSTALL_DIR"
fi

# Ensure target directory exists
mkdir -p "$INSTALL_DIR"

# Copy source files only if source and target differ
if [ "$SOURCE_DIR" != "$INSTALL_DIR" ]; then
    cp -r "$SOURCE_DIR"/windy_dahua_proxy "$INSTALL_DIR/"
    cp "$SOURCE_DIR"/requirements.txt "$INSTALL_DIR/"
    cp "$SOURCE_DIR"/windy-proxy.service "$INSTALL_DIR/"
    cp "$SOURCE_DIR"/README.md "$INSTALL_DIR/" 2>/dev/null || true
    cp "$SOURCE_DIR"/.env.example "$INSTALL_DIR/" 2>/dev/null || true
fi

cd "$INSTALL_DIR"

# Install Python and dependencies
apt-get update
apt-get install -y python3 python3-pip
pip3 install -r requirements.txt

# Ask for camera settings
read -rp "Enter camera snapshot URL [http://camera_ip:port/cgi-bin/snapshot.cgi?channel=1]: " CAM_URL
CAM_URL="${CAM_URL:-http://camera_ip:port/cgi-bin/snapshot.cgi?channel=1}"

read -rp "Enter camera username [camera_user]: " CAM_USER
CAM_USER="${CAM_USER:-camera_user}"

read -rsp "Enter camera password: " CAM_PASS
echo

read -rp "Enter cache time in seconds [60]: " CACHE_TIME
CACHE_TIME="${CACHE_TIME:-60}"

read -rp "Enter proxy listen port [5000]: " LISTEN_PORT
LISTEN_PORT="${LISTEN_PORT:-5000}"

read -rp "Save snapshots for timelapse? [y/N]: " SAVE_ANSWER
if [[ "$SAVE_ANSWER" =~ ^[Yy]$ ]]; then
    SAVE_SNAPSHOTS="true"
    read -rp "Enter save directory [/var/www/windy]: " SAVE_DIR
    SAVE_DIR="${SAVE_DIR:-/var/www/windy}"
    read -rp "Enter save interval in seconds [60]: " SAVE_INTERVAL
    SAVE_INTERVAL="${SAVE_INTERVAL:-60}"
    read -rp "Enter retention period in days [7]: " SAVE_RETENTION_DAYS
    SAVE_RETENTION_DAYS="${SAVE_RETENTION_DAYS:-7}"
    mkdir -p "$SAVE_DIR"
else
    SAVE_SNAPSHOTS="false"
    SAVE_DIR="/var/www/windy"
    SAVE_INTERVAL="60"
    SAVE_RETENTION_DAYS="7"
fi

# Write .env
cat > "$INSTALL_DIR/.env" <<EOF
WINDY_CAM_URL=${CAM_URL}
WINDY_CAM_USER=${CAM_USER}
WINDY_CAM_PASS=${CAM_PASS}
WINDY_CACHE_TIME=${CACHE_TIME}
WINDY_LISTEN_HOST=0.0.0.0
WINDY_LISTEN_PORT=${LISTEN_PORT}
WINDY_SAVE_SNAPSHOTS=${SAVE_SNAPSHOTS}
WINDY_SAVE_DIR=${SAVE_DIR}
WINDY_SAVE_INTERVAL=${SAVE_INTERVAL}
WINDY_SAVE_RETENTION_DAYS=${SAVE_RETENTION_DAYS}
EOF

chmod 600 "$INSTALL_DIR/.env"

# Install systemd service
sed "s|/opt/windy-proxy|$INSTALL_DIR|g" "$INSTALL_DIR/windy-proxy.service" > /etc/systemd/system/windy-proxy.service

systemctl daemon-reload
systemctl enable windy-proxy
systemctl restart windy-proxy

sleep 2
systemctl status windy-proxy --no-pager

echo ""
echo "=== Installation complete ==="
echo "Windy Image URL: http://$(curl -s ifconfig.me 2>/dev/null || echo YOUR_SERVER_IP):${LISTEN_PORT}/snapshot.jpg"
echo "Config file: $INSTALL_DIR/.env"
echo "Logs: journalctl -u windy-proxy -f"
