# Witness Board

**An on-chain evidence and prediction board on Gno.land.** Post a claim with a
source link, let others endorse or challenge it with evidence of their own,
then settle it with the decisive source. Reputation is earned in public and
kept forever — no coins are staked, held, or paid out by the realm.

Built for the [Gnome Tavern Hackathon](https://dorahacks.io/hackathon/gnome-tavern/detail)
(Gno.land, on DoraHacks).

## Try it live (Onyx testnet)

- **Realm:** `gno.land/r/g16exnfut3x8xvzf52vzu5mzwfc04jtq6cqkn4ar/witnessboard`
- **Browse:** https://latest.testnets.gno.land/r/g16exnfut3x8xvzf52vzu5mzwfc04jtq6cqkn4ar/witnessboard
  - `:claim/<id>` — one claim with its full evidence trail
  - `:leaders` — reputation leaderboard
  - `:addr/<g1-address>` — one address's record
  - `:about` — rules and scoring
- **Network:** Onyx testnet, chain ID `onyx-1`, RPC `https://rpc.latest.testnets.gno.land:443`.
  Get free test GNOT from https://faucet.gno.land.

### Live deployment evidence (Onyx, 2 Dec 2026)

- Deploy (`addpkg`) at height **1573379**, tx `pqnRlvtrljCCjiloUJfE/ZXkw5+jxLw8LVAbAKplTBg=`;
  package enabled by GPAS seconds later.
- Seeded demo (heights 1573413–1573422): claim #1 (Onyx chain ID fact) **confirmed**,
  claim #2 (Rhine gauge at Kaub below 115cm on 3 Dec 2026 12:00 UTC) **open** — it is
  resolved with the real PEGELONLINE reading at the cutoff,
  claim #3 ("$20K total pool" headline) **refuted** against the official rules
  ($40,000 total: $10,000 upfront across 16 projects + up to $30,000 Builder Retention).
- Read it back: `gnokey query vm/qeval -data "gno.land/r/g16exnfut3x8xvzf52vzu5mzwfc04jtq6cqkn4ar/witnessboard.ClaimSummary(2)" -remote https://rpc.latest.testnets.gno.land:443`

## How it works

1. **Post a claim** — a statement, a source link, the criteria that would
   settle it, and a deadline block height. The realm rejects claims without a
   plain http(s) source link.
2. **Take a stance** — anyone except the poster may endorse or challenge,
   once per address per claim, and every stance must carry its own evidence
   link. Opinions without evidence do not count here.
3. **Resolve** — the poster settles the claim as `confirmed`, `refuted`, or
   `unresolved`, citing the decisive evidence. If a claim is abandoned past
   its deadline plus a 50,000-block grace period, anyone may mark it
   unresolved, so claims cannot hang open forever.
4. **Reputation** — poster: +3 confirmed, −3 refuted. Endorser: +2 if
   confirmed, −2 if refuted. Challenger: +2 if refuted, −2 if confirmed.
   Unresolved claims move no stance scores.

Every claim, stance, and resolution is a public transaction: the whole
evidence trail can be audited by anyone, forever.

## Use it with gnokey

```bash
REMOTE=https://rpc.latest.testnets.gno.land:443
REALM=gno.land/r/g16exnfut3x8xvzf52vzu5mzwfc04jtq6cqkn4ar/witnessboard

# 1. Post a claim (resolve-by is a block height)
gnokey maketx call -pkgpath $REALM -func PostClaim \
  -args "River gauge will read below 115cm" \
  -args "The gauge at the bridge will read below 115cm at the deadline." \
  -args "https://example.org/gauge" \
  -args "Official gauge reading at the deadline is below 115cm." \
  -args 1500000 \
  -gas-fee 25000ugnot -gas-wanted 25000000 -chainid onyx-1 -remote $REMOTE yourkey

# 2. Endorse or challenge claim #1 (evidence link required)
gnokey maketx call -pkgpath $REALM -func Endorse \
  -args 1 -args "Forecast agrees" -args "https://example.org/forecast" \
  -gas-fee 25000ugnot -gas-wanted 25000000 -chainid onyx-1 -remote $REMOTE yourkey

# 3. Resolve it (poster only, unless abandoned past the grace period)
gnokey maketx call -pkgpath $REALM -func Resolve \
  -args 1 -args confirmed -args "https://example.org/reading" \
  -args "Gauge read 111cm at the deadline." \
  -gas-fee 25000ugnot -gas-wanted 25000000 -chainid onyx-1 -remote $REMOTE yourkey

# Read the board without a key
gnokey query vm/qeval -data "$REALM.ClaimSummary(1)" -remote $REMOTE
gnokey query vm/qeval -data "$REALM.ScoreOf(\"g1...\")" -remote $REMOTE
```

Or use the **Actions** tab on the realm's gnoweb page from a browser wallet.

## For AI agents

Witness Board is built to be driven by agents as well as people:

- **Read:** `ClaimCount()`, `ClaimSummary(id)`, and `ScoreOf(address)` are
  plain queryable functions (`gnokey query vm/qeval`), returning compact,
  machine-friendly answers.
- **Write:** the same `maketx call` commands humans use. This repo ships
  [`agent/post_claim.py`](agent/post_claim.py), which posts a claim from a
  JSON file (it resolves "in N blocks" against the live chain height), so an
  agent or cron job can publish sourced claims unattended. Signing stays in
  your local gnokey keybase; the script never touches keys.
- The design mirrors evidence-mining workflows: a claim is only as good as
  its sources, stances must cite evidence, and resolution requires the
  decisive link — an agent that fabricates sources will watch its on-chain
  reputation sink in public.

## Repository layout

```
witnessboard/   the realm (witnessboard.gno) + unit tests (witnessboard_test.gno)
agent/          post_claim.py — agent client that posts claims from JSON
scripts/        deploy.sh (testnet deploy), demo-flow.sh (full demo scenario)
```

## Develop

Requires the Gno toolchain (https://docs.gno.land/builders/quickstart/):

```bash
cd witnessboard
gno fmt ./...
gno lint ./...
gno test -v ./...   # 8 tests: posting, validation, stance rules, resolution,
                    # reputation math, grace period, rendering, text cleaning
gnodev .            # local chain + gnoweb at http://localhost:8888
```

`./scripts/demo-flow.sh` runs the full demo scenario (3 claims, stances from
three accounts, two resolutions) against a local `gnodev` chain, or against
Onyx with `REMOTE=... CHAINID=onyx-1` overrides.

## Deploy to Onyx testnet

```bash
gnokey add witness            # create a key (testnet only)
# fund it free at https://faucet.gno.land, then:
KEY=witness ./scripts/deploy.sh
```

New packages on Onyx start inert and are enabled by the chain's automatic
package approver (GPAS) after a review pass; status at
https://gpas.latest.testnets.gno.land.

## Design notes

- **No money in the realm.** Reputation-only scoring keeps the contract free
  of custody risk: there is nothing to steal, freeze, or misprice. The board
  is a public record, and the record is the reward.
- **Evidence is mandatory.** `PostClaim`, `Endorse`, and `Challenge` all
  reject calls without a plain http(s) source link, and user text is cleaned
  (single line, no markdown break-out) before it can reach a rendered page.
- **Direct calls only.** State-changing functions require a direct user call
  (`cur.Previous().IsUserCall()` plus a realm-token spoof guard), so another
  realm cannot impersonate a stance or a resolution.
- **Bounded state.** Caps on claims, stances per claim, text lengths, and
  deadline distance keep storage growth predictable.
- **Demo accounts.** The seeded demo claims were posted from three testnet
  accounts (`witness`, `witness2`, `witness3`) controlled by the author to
  demonstrate the multi-party flow; they are disclosed here so the demo
  history is not mistaken for organic adoption.

## License

MIT. The realm code is original work written for this hackathon.
