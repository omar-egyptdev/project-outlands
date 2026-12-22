#!/usr/bin/env python3
"""Package a universal APK into a basic XAPK archive (manifest.json + APK)."""
from __future__ import annotations

import argparse
import json
import os
import zipfile
from pathlib import Path


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--apk", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--package", default="com.projectoutlands.game")
    parser.add_argument("--name", default="Project Outlands")
    parser.add_argument("--version-name", default="0.1.0")
    parser.add_argument("--version-code", default=1, type=int)
    args = parser.parse_args()

    apk = args.apk.resolve()
    output = args.output.resolve()
    if not apk.is_file() or apk.stat().st_size <= 0:
        parser.error(f"APK does not exist or is empty: {apk}")
    output.parent.mkdir(parents=True, exist_ok=True)

    manifest = {
        "xapk_version": 2,
        "package_name": args.package,
        "name": args.name,
        "version_code": args.version_code,
        "version_name": args.version_name,
        "min_sdk_version": 21,
        "target_sdk_version": 34,
        "total_size": apk.stat().st_size,
        "permissions": [],
        "expansions": [],
        "split_apks": []
    }
    with zipfile.ZipFile(output, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
        archive.writestr("manifest.json", json.dumps(manifest, indent=2) + "\n")
        archive.write(apk, apk.name)

    # Verify that the XAPK is a readable ZIP containing its manifest and APK.
    with zipfile.ZipFile(output, "r") as archive:
        names = set(archive.namelist())
        if "manifest.json" not in names or apk.name not in names:
            raise RuntimeError("XAPK verification failed: manifest or APK is missing.")
        json.loads(archive.read("manifest.json").decode("utf-8"))

    print(f"Created {output} ({output.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
