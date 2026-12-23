#!/usr/bin/env python3
"""Fetch a small, hash-pinned set of CC0 Quaternius nature models for the Android build."""
from hashlib import sha1
from pathlib import Path
from urllib.request import Request, urlopen

SOURCE_REPOSITORY = "Touhid-HZ/shooter-asset-library"
SOURCE_COMMIT = "1009454e3be1490de7e25a14191a3f3248b06a6d"
ASSETS = {
    "q-stylized-nature-commontree-1.glb": ("3558b3b278d5e2cc7b2147b58fb33336834adcfb", 2789672),
    "q-stylized-nature-pine-2.glb": ("1c3883fec08e5a25e694b4db4daab5f64516a286", 2449848),
    "q-stylized-nature-bush-common.glb": ("48878e2846cf1635fc7b14e1f9463eaccf8adc9d", 164064),
    "q-stylized-nature-rock-medium-1.glb": ("1fb1198f57b62456bad4c1e25effefb4f23e3f0f", 962304),
    "q-stylized-nature-grass-common-short.glb": ("3c24c85fa9fbf0bb6ba5e1c0c27947c5810f35bf", 42536),
}

def git_blob_sha(data: bytes) -> str:
    header = f"blob {len(data)}\\0".encode("ascii")
    return sha1(header + data).hexdigest()

def main() -> None:
    output_dir = Path("assets/nature")
    output_dir.mkdir(parents=True, exist_ok=True)
    for filename, (expected_sha, expected_size) in ASSETS.items():
        url = (
            f"https://raw.githubusercontent.com/{SOURCE_REPOSITORY}/"
            f"{SOURCE_COMMIT}/assets/nature/{filename}"
        )
        request = Request(url, headers={"User-Agent": "OskolkiMira-Asset-Build/1.0"})
        with urlopen(request, timeout=90) as response:
            data = response.read()
        actual_sha = git_blob_sha(data)
        if len(data) != expected_size or actual_sha != expected_sha:
            raise RuntimeError(
                f"Asset integrity check failed for {filename}: "
                f"size={len(data)}, git_blob_sha={actual_sha}"
            )
        (output_dir / filename).write_bytes(data)
        print(f"Verified {filename}: {len(data)} bytes, {actual_sha}")

if __name__ == "__main__":
    main()
