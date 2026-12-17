import os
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

last_image = None
last_update = 0


def get_snapshot():
    global last_image, last_update
    now = time.time()
    if now - last_update > CACHE_TIME or last_image is None:
        auth = None
        if CAM_USER or CAM_PASS:
            auth = HTTPDigestAuth(CAM_USER, CAM_PASS)
        r = requests.get(CAM_URL, auth=auth, timeout=10)
        if r.status_code == 200:
            last_image = r.content
            last_update = now
        else:
            raise Exception("Camera HTTP {}".format(r.status_code))
    return last_image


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
