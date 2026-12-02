#!/usr/bin/env bash
# Full Witness Board demo flow against a chain (local gnodev by default,
# Onyx testnet with REMOTE/CHAINID overrides).
#
#   ./scripts/demo-flow.sh            # local gnodev (chainid dev)
#   REMOTE=https://rpc.latest.testnets.gno.land:443 CHAINID=onyx-1 ./scripts/demo-flow.sh
#
# Keys: witness (poster), witness2, witness3 — demo accounts, disclosed in
# the README. Password is read from $GNOKEY_PASSWORD or prompted by gnokey.
set -euo pipefail

REMOTE="${REMOTE:-http://localhost:26657}"
CHAINID="${CHAINID:-dev}"
PKG="${PKG:-gno.land/r/g16exnfut3x8xvzf52vzu5mzwfc04jtq6cqkn4ar/witnessboard}"
GAS="-gas-fee 25000ugnot -gas-wanted 25000000"

call() { # call <key> <func> [args...]
  local key="$1"; shift
  local func="$1"; shift
  local argflags=()
  for a in "$@"; do argflags+=(-args "$a"); done
  echo "\$ gnokey maketx call -pkgpath $PKG -func $func ${argflags[*]} ... $key"
  if [ -n "${GNOKEY_PASSWORD:-}" ]; then
    printf '%s\n' "$GNOKEY_PASSWORD" | gnokey maketx call -pkgpath "$PKG" -func "$func" "${argflags[@]}" \
      $GAS -chainid "$CHAINID" -remote "$REMOTE" -insecure-password-stdin "$key"
  else
    gnokey maketx call -pkgpath "$PKG" -func "$func" "${argflags[@]}" \
      $GAS -chainid "$CHAINID" -remote "$REMOTE" "$key"
  fi
  echo
}

height() {
  curl -s "$REMOTE/status" | python3 -c "import json,sys; print(json.load(sys.stdin)['result']['sync_info']['latest_block_height'])"
}

H=$(height)
echo "chain height: $H"
RESOLVE_BY=$((H + 100000))

echo "=== Claim 1: a verifiable fact (will be confirmed) ==="
call witness PostClaim \
  "Onyx is the current Gno.land testnet, chain ID onyx-1" \
  "The Gno.land documentation lists Onyx (chain ID onyx-1) as the current testnet running mainnet release-candidate code." \
  "https://docs.gno.land/builders/getting-started/" \
  "The official getting-started docs name onyx-1 as the testnet chain ID." \
  "$RESOLVE_BY"

echo "=== Claim 2: a live prediction (stays open) ==="
call witness PostClaim \
  "Rhine gauge at Kaub reads below 115cm on 3 Dec 2026, 12:00 UTC" \
  "PEGELONLINE station Kaub (25700100) will report a water level below 115cm at 12:00 UTC on 3 December 2026." \
  "https://www.pegelonline.wsv.de/gast/stammdaten?pegelnr=25700100" \
  "The PEGELONLINE Kaub reading timestamped 3 Dec 2026 12:00 UTC (13:00 MEZ) is below 115cm." \
  "$RESOLVE_BY"

echo "=== Claim 3: a wrong headline number (will be refuted) ==="
call witness PostClaim \
  "The Gnome Tavern prize pool is 20,000 dollars in total" \
  "Several announcements headline the Gnome Tavern Hackathon prize pool as 20,000 dollars total." \
  "https://coinfomania.com/gnos-gnome-tavern-hackathon-launches-with-20k-in-prizes/" \
  "The official hackathon rules state a 20,000 dollar total pool." \
  "$RESOLVE_BY"

echo "=== Stances ==="
call witness2 Endorse 1 "The docs table lists onyx-1 as the testnet chain ID." "https://docs.gno.land/builders/getting-started/"
call witness2 Endorse 3 "The launch article headlines a 20K pool." "https://coinfomania.com/gnos-gnome-tavern-hackathon-launches-with-20k-in-prizes/"
call witness3 Challenge 3 "The detailed rules describe 10K upfront plus up to 30K retention." "https://dorahacks.io/hackathon/gnome-tavern/detail"
call witness3 Endorse 2 "BfG forecast for Kaub points below 115cm by 3 Dec." "https://www.pegelonline.wsv.de/gast/stammdaten?pegelnr=25700100"
call witness2 Challenge 2 "Upstream releases could push the level back up." "https://www.pegelonline.wsv.de/gast/stammdaten?pegelnr=25700100"

echo "=== Resolutions ==="
call witness Resolve 1 confirmed "https://docs.gno.land/builders/getting-started/" "Docs confirm: testnet chain ID is onyx-1, RPC rpc.onyx.testnets.gno.land."
call witness Resolve 3 refuted "https://dorahacks.io/hackathon/gnome-tavern/detail" "Official rules: 40,000 total (10,000 upfront across 16 projects plus up to 30,000 Builder Retention). The 20K headline understates the pool."

echo "=== Read back ==="
for expr in "ClaimCount()" "ClaimSummary(1)" "ClaimSummary(2)" "ClaimSummary(3)"; do
  echo "\$ gnokey query vm/qeval -data \"$PKG.$expr\""
  gnokey query vm/qeval -data "$PKG.$expr" -remote "$REMOTE"
  echo
done
echo "Board: ${REMOTE%:*}/r/g16exnfut3x8xvzf52vzu5mzwfc04jtq6cqkn4ar/witnessboard (gnoweb)"
