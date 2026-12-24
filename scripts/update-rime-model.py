#!/usr/bin/env python3
"""Pin the current Rime LTS asset and its published digest; never auto-merge it."""
import argparse
import base64
import json
import os
from pathlib import Path
import re
import urllib.request

REPOSITORY = "amzxyz/rime-wanxiang-data"
ASSET_NAME = "wanxiang-lts-zh-hans.gram"
ROOT = Path(__file__).resolve().parents[1]
BLOCK = re.compile(r"^  wanxiangGrammar = pkgs\.fetchurl \{\n.*?^  \};", re.M | re.S)


def select_asset(release):
    if release.get("tag_name") != "LTS" or release.get("draft"):
        raise ValueError("expected a published LTS release")
    assets = [a for a in release.get("assets", []) if a.get("name") == ASSET_NAME]
    if len(assets) != 1:
        raise ValueError("expected exactly one matching grammar asset")
    asset = assets[0]
    if type(asset.get("id")) is not int or asset["id"] <= 0:
        raise ValueError("invalid asset ID")
    if (
        asset.get("state") != "uploaded"
        or type(asset.get("size")) is not int
        or asset["size"] <= 0
    ):
        raise ValueError("grammar asset is not fully uploaded")
    digest = asset.get("digest", "")
    if not isinstance(digest, str) or not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
        raise ValueError("GitHub did not publish a valid SHA-256 digest")
    sri = "sha256-" + base64.b64encode(bytes.fromhex(digest[7:])).decode()
    return asset["id"], sri


def render(source, asset_id, sri):
    replacement = f'''  wanxiangGrammar = pkgs.fetchurl {{
    name = "{ASSET_NAME}";
    # Asset IDs pin content; the LTS tag itself is mutable. Updated by the root script.
    url = "https://api.github.com/repos/{REPOSITORY}/releases/assets/{asset_id}";
    curlOptsList = [
      "-H"
      "Accept: application/octet-stream"
    ];
    hash = "{sri}";
  }};'''
    if len(BLOCK.findall(source)) != 1:
        raise ValueError("expected exactly one wanxiangGrammar fetchurl block")
    return BLOCK.sub(lambda _: replacement, source)


def fetch_release():
    headers = {"Accept": "application/vnd.github+json", "User-Agent": "nixos-rime-updater"}
    if token := os.environ.get("GITHUB_TOKEN"):
        headers["Authorization"] = f"Bearer {token}"
    request = urllib.request.Request(
        f"https://api.github.com/repos/{REPOSITORY}/releases/tags/LTS", headers=headers
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--metadata", type=Path, help="use a saved GitHub release response")
    parser.add_argument("--file", type=Path, default=ROOT / "home/desktop/fcitx5.nix")
    parser.add_argument("--check", action="store_true", help="report drift without editing")
    args = parser.parse_args()
    release = json.loads(args.metadata.read_text()) if args.metadata else fetch_release()
    asset_id, sri = select_asset(release)
    source = args.file.read_text()
    updated = render(source, asset_id, sri)
    changed = updated != source
    if changed and not args.check:
        args.file.write_text(updated)
    if output := os.environ.get("GITHUB_OUTPUT"):
        with open(output, "a") as stream:
            stream.write(f"asset_id={asset_id}\nchanged={str(changed).lower()}\n")
    print(f"Rime asset {asset_id}: {'update available' if changed else 'already pinned'}")
    return int(changed and args.check)


if __name__ == "__main__":
    raise SystemExit(main())
