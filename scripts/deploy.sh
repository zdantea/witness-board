#!/usr/bin/env bash
# Deploy Witness Board to the Gno.land Onyx testnet.
#
# Prereqs:
#   - gno + gnokey on PATH (https://docs.gno.land/builders/quickstart/)
#   - a gnokey key funded from https://faucet.gno.land (free testnet GNOT)
#
# Usage:
#   KEY=witness ./scripts/deploy.sh
set -euo pipefail

KEY="${KEY:-witness}"
REMOTE="https://rpc.latest.testnets.gno.land:443"
CHAINID="onyx-1"
cd "$(dirname "$0")/../witnessboard"

ADDR="$(gnokey list | awk -v k="$KEY" '$0 ~ k {print}' | grep -o 'g1[0-9a-z]*' | head -1)"
if [ -z "$ADDR" ]; then
  echo "key '$KEY' not found. Create one with: gnokey add $KEY" >&2
  exit 1
fi
PKG="gno.land/r/${ADDR}/witnessboard"
echo "deployer: $ADDR"
echo "pkgpath:  $PKG"

echo "--- balance ---"
gnokey query "bank/balances/${ADDR}" -remote "$REMOTE"

echo "--- format + lint + test ---"
gno fmt ./...
gno lint ./...
gno test -v ./...

echo "--- deploy (addpkg) ---"
# gnomod.toml must declare the final pkgpath.
sed -i "s|^module = .*|module = \"${PKG}\"|" gnomod.toml
gnokey maketx addpkg \
  -pkgpath "$PKG" \
  -pkgdir . \
  -gas-fee 40000ugnot -gas-wanted 40000000 \
  -chainid "$CHAINID" -remote "$REMOTE" \
  "$KEY"

echo
echo "Deployed. The testnet enables new packages after an automatic review"
echo "(usually seconds; status: https://gpas.latest.testnets.gno.land)."
echo "View it at: https://latest.testnets.gno.land/r/${ADDR}/witnessboard"
