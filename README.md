# Windy Cam Proxy

Tiny Flask proxy that fetches an IP camera snapshot and exposes it as a public URL for [Windy.com webcams](https://webcams-admin.windy.com/).

Tested with Dahua cameras. The camera stays in your local network; only this proxy is reachable from the internet.

## Features

- HTTP Digest authentication to camera
- In-memory image cache (configurable)
- Optional snapshot saving for timelapse
- Automatic cleanup of old snapshots
- No credentials in source code — all settings live in `.env`
- Systemd service included
- One-command installer

## Quick install

On your server run:

```bash
curl -sSL -o /tmp/install-windy-proxy.sh https://raw.githubusercontent.com/akor4eg/windy-proxy/main/install.sh
sudo bash /tmp/install-windy-proxy.sh
```

Or clone and run the installer manually:

```bash
git clone https://github.com/akor4eg/windy-proxy.git
cd windy-proxy
sudo ./install.sh
```

The installer will ask for:
- camera snapshot URL
- camera username/password
- cache time
- proxy listen port
- whether to save snapshots for timelapse

Then it creates `.env`, installs dependencies and starts a systemd service.

## Manual install

```bash
sudo apt-get update
sudo apt-get install -y python3 python3-pip

git clone https://github.com/akor4eg/windy-proxy.git /opt/windy-proxy
cd /opt/windy-proxy
pip3 install -r requirements.txt

cp .env.example .env
nano .env
python3 -m windy_dahua_proxy.server
```

## Configuration

All settings are read from `.env` in the working directory:

```text
WINDY_CAM_URL=http://camera_ip:port/cgi-bin/snapshot.cgi?channel=1
WINDY_CAM_USER=camera_user
WINDY_CAM_PASS=your_secure_password
WINDY_CACHE_TIME=60
WINDY_LISTEN_HOST=0.0.0.0
WINDY_LISTEN_PORT=5000
WINDY_SAVE_SNAPSHOTS=false
WINDY_SAVE_DIR=/var/www/windy
WINDY_SAVE_INTERVAL=60
WINDY_SAVE_RETENTION_DAYS=7
```

| Variable | Default | Description |
|---|---|---|
| `WINDY_CAM_URL` | `http://camera_ip:port/cgi-bin/snapshot.cgi?channel=1` | Camera snapshot URL |
| `WINDY_CAM_USER` | `camera_user` | Camera user |
| `WINDY_CAM_PASS` | *(empty)* | Camera password |
| `WINDY_CACHE_TIME` | `60` | Cache image for N seconds |
| `WINDY_LISTEN_HOST` | `0.0.0.0` | Bind address |
| `WINDY_LISTEN_PORT` | `5000` | Bind port |
| `WINDY_SAVE_SNAPSHOTS` | `false` | Save snapshots to disk |
| `WINDY_SAVE_DIR` | `/var/www/windy` | Directory for saved snapshots |
| `WINDY_SAVE_INTERVAL` | `60` | Seconds between saves |
| `WINDY_SAVE_RETENTION_DAYS` | `7` | Days to keep old snapshots |

## Systemd service

If you used `install.sh`, the service is already installed. Otherwise:

```bash
sudo cp windy-proxy.service /etc/systemd/system/windy-proxy.service
sudo systemctl daemon-reload
sudo systemctl enable windy-proxy
sudo systemctl start windy-proxy
sudo systemctl status windy-proxy
```

## Timelapse

Set `WINDY_SAVE_SNAPSHOTS=true` to save every fetched snapshot to disk. Files are stored in subfolders by date:

```text
/var/www/windy/
├── 2026-12-19/
│   ├── 2026-12-19_12-00-00.jpg
│   ├── 2026-12-19_12-01-00.jpg
│   └── ...
```

Use `WINDY_SAVE_INTERVAL` to control how often snapshots are saved, and `WINDY_SAVE_RETENTION_DAYS` to automatically delete old folders.

## Windy.com setup

In the Windy webcams admin panel set the **Image URL** to:

```text
http://YOUR_SERVER_IP:5000/snapshot.jpg
```

## Security notes

- Create a dedicated camera user with only live-view permission.
- Do not expose the camera web UI to the internet directly.
- Restrict port `5000` on your server firewall if possible.
- `.env` contains the camera password; keep it readable only by root (`chmod 600 .env`).
