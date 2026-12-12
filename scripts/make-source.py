#!/usr/bin/env python3
"""SideStore / AltStore 用 source.json を生成する。

使い方:
  make-source.py <owner/repo> <tag> <ipa-path>
例:
  make-source.py example/offlinesaver v0.1.0 OfflineSaver-unsigned.ipa
"""
import json
import os
import sys
from datetime import datetime, timezone

repo, tag, ipa_path = sys.argv[1], sys.argv[2], sys.argv[3]
version = tag.lstrip("v")
download_url = (
    f"https://github.com/{repo}/releases/download/{tag}/"
    f"{os.path.basename(ipa_path)}"
)

source = {
    "name": "OfflineSaver",
    "identifier": "com.example.offlinesaver.source",
    "subtitle": "OfflineSaver updates",
    "description": "Safari extension + app for saving permitted videos offline (1080p max).",
    "website": f"https://github.com/{repo}",
    "iconURL": f"https://github.com/{repo.split('/')[0]}.png",
    "tintColor": "#FF0000",
    "featuredApps": ["com.example.offlinesaver"],
    "apps": [
        {
            "name": "OfflineSaver",
            "bundleIdentifier": "com.example.offlinesaver",
            "developerName": repo.split("/")[0],
            "subtitle": "Save permitted videos offline",
            "localizedDescription": (
                "Save your own or otherwise permitted videos for offline viewing. "
                "1080p max, H.264 + AAC, MP4."
            ),
            "iconURL": f"https://github.com/{repo.split('/')[0]}.png",
            "screenshotURLs": [],
            "tintColor": "#FF0000",
            "category": "utilities",
            "versions": [
                {
                    "version": version,
                    "date": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
                    "localizedDescription": f"Release {tag}",
                    "downloadURL": download_url,
                    "size": os.path.getsize(ipa_path),
                    "minOSVersion": "17.0",
                }
            ],
            "appPermissions": {"entitlements": [], "privacy": {}},
        }
    ],
    "news": [],
}

with open("source.json", "w", encoding="utf-8") as f:
    json.dump(source, f, ensure_ascii=False, indent=2)
print("wrote source.json for", download_url)
