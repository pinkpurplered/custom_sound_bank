#!/usr/bin/env python3
"""Set App Store availability for Custom Sound Bank (idempotent).

Review can pass while App Availability is unset. App Store Connect then shows
"This app was removed from sale" even though the version is READY_FOR_SALE.
This script creates availability for all territories via POST /v2/appAvailabilities.
"""

from __future__ import annotations

import json
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

import jwt
from cryptography.hazmat.primitives import serialization

BUNDLE_ID = "com.pinkpurplered.CustomSoundBank"
API_KEY_PATH = Path(__file__).resolve().parent.parent / "fastlane" / "api_key.json"


def load_token() -> str:
    cfg = json.loads(API_KEY_PATH.read_text())
    key = serialization.load_pem_private_key(cfg["key"].encode(), password=None)
    return jwt.encode(
        {"iss": cfg["issuer_id"], "exp": int(time.time()) + 1200, "aud": "appstoreconnect-v1"},
        key,
        algorithm="ES256",
        headers={"kid": cfg["key_id"]},
    )


def request(method: str, path: str, token: str, body: dict | None = None, v2: bool = False) -> tuple[int, dict]:
    base = "https://api.appstoreconnect.apple.com/v2/" if v2 else "https://api.appstoreconnect.apple.com/v1/"
    data = json.dumps(body).encode() if body else None
    req = urllib.request.Request(
        base + path,
        data=data,
        headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
        method=method,
    )
    try:
        with urllib.request.urlopen(req) as resp:
            return resp.status, json.loads(resp.read())
    except urllib.error.HTTPError as exc:
        return exc.code, json.loads(exc.read())


def main() -> int:
    token = load_token()

    status, body = request("GET", f"apps?filter[bundleId]={BUNDLE_ID}", token)
    if status != 200 or not body.get("data"):
        print("App not found:", body, file=sys.stderr)
        return 1

    app_id = body["data"][0]["id"]
    app_name = body["data"][0]["attributes"]["name"]
    print(f"App: {app_name} ({app_id})")

    status, _ = request("GET", f"apps/{app_id}/appAvailabilityV2", token)
    if status == 200:
        print("Availability already set — nothing to do.")
        return 0
    if status != 404:
        print(f"Unexpected availability status {status}", file=sys.stderr)
        return 1

    territories: list[str] = []
    next_path = "territories?limit=200"
    while next_path:
        status, page = request("GET", next_path, token)
        if status != 200:
            print("Failed to list territories:", page, file=sys.stderr)
            return 1
        territories.extend(item["id"] for item in page["data"])
        next_url = page.get("links", {}).get("next")
        next_path = next_url.split("/v1/")[-1] if next_url else ""

    payload = {
        "data": {
            "type": "appAvailabilities",
            "attributes": {"availableInNewTerritories": True},
            "relationships": {
                "app": {"data": {"type": "apps", "id": app_id}},
                "territoryAvailabilities": {
                    "data": [{"type": "territoryAvailabilities", "id": f"${{{t}}}"} for t in territories]
                },
            },
        },
        "included": [
            {
                "type": "territoryAvailabilities",
                "id": f"${{{t}}}",
                "attributes": {"available": True},
                "relationships": {"territory": {"data": {"type": "territories", "id": t}}},
            }
            for t in territories
        ],
    }

    status, result = request("POST", "appAvailabilities", token, payload, v2=True)
    if status not in (200, 201):
        print("Failed to create availability:", json.dumps(result, indent=2), file=sys.stderr)
        return 1

    print(f"Created availability for {len(territories)} territories.")
    print("Changes may take up to 24 hours to appear in the public App Store catalog.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
