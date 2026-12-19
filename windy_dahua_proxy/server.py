import datetime
import os
import shutil
import threading
import time
import traceback

import requests
from flask import Flask, Response
from requests.auth import HTTPDigestAuth


def load_env(filepath=".env"):
    """Load KEY=VALUE pairs from a simple .env file."""
    if not os.path.exists(filepath):
        return
    with open(filepath, "r") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            key = key.strip()
            value = value.strip()
            if key and key not in os.environ:
                os.environ[key] = value


load_env()

app = Flask(__name__)

CAM_URL = os.environ.get(
    "WINDY_CAM_URL", "http://camera_ip:port/cgi-bin/snapshot.cgi?channel=1"
)
CAM_USER = os.environ.get("WINDY_CAM_USER", "camera_user")
CAM_PASS = os.environ.get("WINDY_CAM_PASS", "")
CACHE_TIME = int(os.environ.get("WINDY_CACHE_TIME", "60"))
LISTEN_HOST = os.environ.get("WINDY_LISTEN_HOST", "0.0.0.0")
LISTEN_PORT = int(os.environ.get("WINDY_LISTEN_PORT", "5000"))

SAVE_SNAPSHOTS = os.environ.get("WINDY_SAVE_SNAPSHOTS", "false").lower() in (
    "true",
    "1",
    "yes",
)
SAVE_DIR = os.environ.get("WINDY_SAVE_DIR", "/var/www/windy")
SAVE_INTERVAL = int(os.environ.get("WINDY_SAVE_INTERVAL", "60"))
SAVE_RETENTION_DAYS = int(os.environ.get("WINDY_SAVE_RETENTION_DAYS", "7"))

last_image = None
last_update = 0


def get_auth():
    if CAM_USER or CAM_PASS:
        return HTTPDigestAuth(CAM_USER, CAM_PASS)
    return None


def fetch_snapshot():
    r = requests.get(CAM_URL, auth=get_auth(), timeout=10)
    if r.status_code == 200:
        return r.content
    raise Exception("Camera HTTP {}".format(r.status_code))


def get_snapshot():
    global last_image, last_update
    now = time.time()
    if now - last_update > CACHE_TIME or last_image is None:
        last_image = fetch_snapshot()
        last_update = now
    return last_image


def save_snapshot_to_disk(image_data):
    now = datetime.datetime.now()
    date_dir = os.path.join(SAVE_DIR, now.strftime("%Y-%m-%d"))
    if not os.path.exists(date_dir):
        os.makedirs(date_dir)
    filename = now.strftime("%Y-%m-%d_%H-%M-%S.jpg")
    filepath = os.path.join(date_dir, filename)
    with open(filepath, "wb") as f:
        f.write(image_data)


def cleanup_old_snapshots():
    if SAVE_RETENTION_DAYS <= 0:
        return
    cutoff = time.time() - SAVE_RETENTION_DAYS * 86400
    if not os.path.exists(SAVE_DIR):
        return
    for date_folder in os.listdir(SAVE_DIR):
        folder_path = os.path.join(SAVE_DIR, date_folder)
        if not os.path.isdir(folder_path):
            continue
        try:
            folder_time = time.mktime(time.strptime(date_folder, "%Y-%m-%d"))
            if folder_time < cutoff:
                shutil.rmtree(folder_path)
        except ValueError:
            continue


def snapshot_worker():
    while True:
        try:
            img = fetch_snapshot()
            save_snapshot_to_disk(img)
            cleanup_old_snapshots()
        except Exception:
            pass
        time.sleep(SAVE_INTERVAL)


if SAVE_SNAPSHOTS:
    if not os.path.exists(SAVE_DIR):
        os.makedirs(SAVE_DIR)
    worker = threading.Thread(target=snapshot_worker, daemon=True)
    worker.start()


@app.route("/snapshot.jpg")
def snapshot():
    try:
        img = get_snapshot()
        return Response(img, mimetype="image/jpeg")
    except Exception as e:
        return "Error: {}<br><pre>{}</pre>".format(str(e), traceback.format_exc()), 500


@app.route("/")
def index():
    return snapshot()


def main():
    app.run(host=LISTEN_HOST, port=LISTEN_PORT, threaded=True)


if __name__ == "__main__":
    main()
