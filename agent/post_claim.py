#!/usr/bin/env python3
"""Agent client for Witness Board.

Posts an evidence-backed claim to the Witness Board realm on the Gno.land
Onyx testnet from a JSON file, so an AI agent (or a cron job) can publish
claims without a browser.

Usage:
    python3 post_claim.py claim.json [--key NAME] [--realm PATH] [--dry-run]

claim.json:
    {
      "title": "River gauge will read below 115cm",
      "statement": "The gauge at the bridge will read below 115cm ...",
      "source_url": "https://example.org/gauge",
      "criteria": "Official gauge reading at the deadline is below 115cm.",
      "resolve_in_blocks": 20000
    }

The script reads the current chain height from the public RPC, converts
resolve_in_blocks into an absolute resolve-by height, and submits a
PostClaim transaction with gnokey. It never holds keys itself: signing is
done by your local gnokey keybase.

Requires: gnokey on PATH (or $GNOKEY), Python 3.9+ stdlib only.
"""

import argparse
import json
import os
import subprocess
import sys
import urllib.request

RPC = "https://rpc.latest.testnets.gno.land:443"
CHAIN_ID = "onyx-1"
DEFAULT_REALM = "gno.land/r/g16exnfut3x8xvzf52vzu5mzwfc04jtq6cqkn4ar/witnessboard"


def current_height(rpc: str) -> int:
    req = urllib.request.Request(rpc + "/status", headers={"User-Agent": "witnessboard-agent"})
    with urllib.request.urlopen(req, timeout=20) as resp:
        data = json.load(resp)
    return int(data["result"]["sync_info"]["latest_block_height"])


def main() -> int:
    ap = argparse.ArgumentParser(description="Post a claim to Witness Board")
    ap.add_argument("claim_json", help="path to claim JSON file")
    ap.add_argument("--key", default=os.environ.get("GNOKEY_NAME", "witness"),
                    help="gnokey key name to sign with (default: $GNOKEY_NAME or 'witness')")
    ap.add_argument("--realm", default=os.environ.get("WITNESSBOARD_REALM", DEFAULT_REALM),
                    help="realm pkgpath")
    ap.add_argument("--rpc", default=RPC, help="RPC endpoint")
    ap.add_argument("--dry-run", action="store_true", help="print the command, do not send")
    args = ap.parse_args()

    with open(args.claim_json, "r", encoding="utf-8") as f:
        claim = json.load(f)

    for field in ("title", "statement", "source_url", "criteria"):
        if not claim.get(field):
            print(f"error: claim JSON missing '{field}'", file=sys.stderr)
            return 2

    resolve_in = int(claim.get("resolve_in_blocks", 20000))
    height = current_height(args.rpc)
    resolve_by = height + resolve_in
    print(f"chain height {height}; claim resolves by height {resolve_by} (+{resolve_in} blocks)")

    gnokey = os.environ.get("GNOKEY", "gnokey")
    cmd = [
        gnokey, "maketx", "call",
        "-pkgpath", args.realm,
        "-func", "PostClaim",
        "-args", claim["title"],
        "-args", claim["statement"],
        "-args", claim["source_url"],
        "-args", claim["criteria"],
        "-args", str(resolve_by),
        "-gas-fee", "25000ugnot",
        "-gas-wanted", "25000000",
        "-chainid", CHAIN_ID,
        "-remote", args.rpc,
        args.key,
    ]
    print(" ".join(repr(c) if " " in c else c for c in cmd))
    if args.dry_run:
        return 0

    proc = subprocess.run(cmd, capture_output=True, text=True)
    sys.stdout.write(proc.stdout)
    sys.stderr.write(proc.stderr)
    if proc.returncode != 0:
        print("error: gnokey call failed", file=sys.stderr)
        return proc.returncode
    # gnokey prints the return value like "(3 int)" on success.
    for line in proc.stdout.splitlines():
        line = line.strip()
        if line.startswith("(") and line.endswith("int)"):
            print(f"claim id: {line[1:-4].strip()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
