#!/bin/bash
set -e

INSTALL_DIR="/opt/windy-proxy"
REPO_URL="https://github.com/akor4eg/windy-proxy.git"

if [ "$EUID" -ne 0 ]; then
    echo "Please run as root (use sudo)"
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

# Ensure target directory exists and copy source
mkdir -p "$INSTALL_DIR"
cp -r "$SOURCE_DIR"/windy_dahua_proxy "$INSTALL_DIR/"
cp "$SOURCE_DIR"/requirements.txt "$INSTALL_DIR/"
cp "$SOURCE_DIR"/windy-proxy.service "$INSTALL_DIR/"
cp "$SOURCE_DIR"/README.md "$INSTALL_DIR/" 2>/dev/null || true
cp "$SOURCE_DIR"/.env.example "$INSTALL_DIR/" 2>/dev/null || true

cd "$INSTALL_DIR"

# Install Python and dependencies
apt-get update
apt-get install -y python3 python3-pip
pip3 install -r requirements.txt

# Ask for camera settings
read -rp "Enter Dahua camera IP [camera_ip]: " CAM_IP
CAM_IP="${CAM_IP:-camera_ip}"

read -rp "Enter Dahua camera HTTP port [80]: " CAM_PORT
CAM_PORT="${CAM_PORT:-80}"

read -rp "Enter snapshot channel [1]: " CHANNEL
CHANNEL="${CHANNEL:-1}"

read -rp "Enter camera username [camera_user]: " CAM_USER
CAM_USER="${CAM_USER:-camera_user}"

read -rsp "Enter camera password: " CAM_PASS
echo

read -rp "Enter cache time in seconds [60]: " CACHE_TIME
CACHE_TIME="${CACHE_TIME:-60}"

read -rp "Enter proxy listen port [5000]: " LISTEN_PORT
LISTEN_PORT="${LISTEN_PORT:-5000}"

# Write .env
cat > "$INSTALL_DIR/.env" <<EOF
WINDY_CAM_URL=http://${CAM_IP}:${CAM_PORT}/cgi-bin/snapshot.cgi?channel=${CHANNEL}
WINDY_CAM_USER=${CAM_USER}
WINDY_CAM_PASS=${CAM_PASS}
WINDY_CACHE_TIME=${CACHE_TIME}
WINDY_LISTEN_HOST=0.0.0.0
WINDY_LISTEN_PORT=${LISTEN_PORT}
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
