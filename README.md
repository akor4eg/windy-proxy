# Windy Dahua Proxy

Tiny Flask proxy that fetches a Dahua IP camera snapshot and exposes it as a public URL for [Windy.com webcams](https://webcams-admin.windy.com/).

The camera stays behind your firewall; only this proxy is reachable from the internet.

## Features

- HTTP Digest authentication to Dahua camera
- In-memory image cache (configurable)
- No hardcoded credentials — all settings come from environment variables
- Systemd service included

## Install

### Option 1: install directly from GitHub

```bash
pip3 install git+https://github.com/YOUR_USERNAME/YOUR_PRIVATE_REPO.git
```

Then run:

```bash
WINDY_CAM_URL="http://192.168.1.108/cgi-bin/snapshot.cgi?channel=1" \
WINDY_CAM_USER="windy" \
WINDY_CAM_PASS="your_secure_password" \
windy-dahua-proxy
```

### Option 2: clone and install manually

```bash
git clone https://github.com/YOUR_USERNAME/YOUR_PRIVATE_REPO.git /opt/windy-dahua-proxy
cd /opt/windy-dahua-proxy
pip3 install -r requirements.txt
```

Run:

```bash
export WINDY_CAM_URL="http://192.168.1.108/cgi-bin/snapshot.cgi?channel=1"
export WINDY_CAM_USER="windy"
export WINDY_CAM_PASS="your_secure_password"
python3 -m windy_dahua_proxy.server
```

## Configuration

All settings are passed via environment variables:

| Variable | Default | Description |
|---|---|---|
| `WINDY_CAM_URL` | `http://192.168.1.108/cgi-bin/snapshot.cgi?channel=1` | Dahua snapshot URL |
| `WINDY_CAM_USER` | `windy` | Camera user |
| `WINDY_CAM_PASS` | *(empty)* | Camera password |
| `WINDY_CACHE_TIME` | `60` | Cache image for N seconds |
| `WINDY_LISTEN_HOST` | `0.0.0.0` | Bind address |
| `WINDY_LISTEN_PORT` | `5000` | Bind port |

Copy `.env.example` to `.env`, fill in your values and source it:

```bash
cp .env.example .env
nano .env
source .env
```

## Systemd service

Edit `windy-proxy.service` to set your real `WINDY_CAM_URL`, `WINDY_CAM_USER` and `WINDY_CAM_PASS`, then install it:

```bash
cp windy-proxy.service /etc/systemd/system/windy-proxy.service
systemctl daemon-reload
systemctl enable windy-proxy
systemctl start windy-proxy
systemctl status windy-proxy
```

## Windy.com setup

In the Windy webcams admin panel set the **Image URL** to:

```text
http://YOUR_SERVER_IP:5000/snapshot.jpg
```

## Security notes

- Create a dedicated camera user with only live-view permission.
- Do not expose the Dahua camera web UI to the internet directly.
- Restrict port `5000` on your server firewall to Windy IP ranges if possible.
