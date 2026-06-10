#!/usr/bin/env python3

import base64
import json
import os
import ssl
import sys
import time
import urllib.error
import urllib.request

TIMEOUT_S = 3600
INTERVAL_S = 20
WARMUP_S = 60
OK_NEEDED = 3
API_PATH = "/api/v1/node/services"
REQUEST_TIMEOUT_S = 30


def load_ips() -> list[str]:
    nodes = json.loads(os.environ["TF_VAR_mgr_nodes"])
    return [node["ipv4"] for node in nodes.values()]


def request_status_code(url: str, user: str, password: str, context: ssl.SSLContext) -> int:
    req = urllib.request.Request(url)
    credentials = f"{user}:{password}".encode("utf-8")
    auth = base64.b64encode(credentials).decode("ascii")
    req.add_header("Authorization", f"Basic {auth}")
    try:
        with urllib.request.urlopen(req, timeout=REQUEST_TIMEOUT_S, context=context) as resp:
            return int(resp.status)
    except urllib.error.HTTPError as err:
        return int(err.code)
    except Exception:
        return 0


def main() -> int:
    user = os.environ["TF_VAR_provider_nsx_user"]
    password = os.environ["TF_VAR_provider_nsx_pass"]
    ips = load_ips()
    ssl_context = ssl._create_unverified_context()

    time.sleep(WARMUP_S)

    for ip in ips:
        ok = 0
        deadline = time.time() + TIMEOUT_S
        print(f"waiting for stable NSX API on {ip} ...")
        while ok < OK_NEEDED:
            if time.time() > deadline:
                print(f"timeout {ip}", file=sys.stderr)
                return 1
            code = request_status_code(f"https://{ip}{API_PATH}", user, password, ssl_context)
            if code == 200:
                ok += 1
            else:
                ok = 0
            if ok < OK_NEEDED:
                time.sleep(INTERVAL_S)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
