# mirage/qubes-mirage-firewall#243 and #244: end-to-end tests on bare-metal Qubes OS 4.3.2

A compromised client qube can bypass the firewall rules set for it in dom0 in two ways. A DNS-only rule (`specialtarget=dns`) with `proto=` lets it send to any address and port (#238), and a `drop dsthost=` rule is skipped when the name can't be resolved (#239). The maintainer, palainp, opened his own fixes, #243 (point 1 of #238) and #244 (points 1 and 2 of #239), on 13 Dec 2026 and asked for them to be tested. In live tests on bare metal, both fix what they claim, and the normal-use checks gave the same results as main at the time (`80bdb884`, 13 Dec).

Both PRs are open on 18 December 2026.

| PR | Result | Details |
|---|---|---|
| [#243](https://github.com/mirage/qubes-mirage-firewall/pull/243) | a DNS-only rule with `proto=udp` or `proto=tcp` now only lets DNS to the Qubes DNS addresses on port 53 through; main and the PR's base forward UDP or TCP to any address and port | [243.md](243.md) |
| [#244](https://github.com/mirage/qubes-mirage-firewall/pull/244) | `dsthost=` rules resolve behind an OpenBSD-like netvm (`--ipv4-gw`); when DNS doesn't answer, a `drop dsthost=` rule drops instead of being skipped | [244.md](244.md) |
| question on #244 (point 3 of #239) | a reply to the firewall's own lookup, not another client's reply, can reach a client when ports collide; very low probability | [point 3](question-239-point3.md) |

The answer to point 3 comes from source inspection and a harness using real mirage-nat, not a live test. Traces for the two PR comments: [traces-243.md](traces-243.md), [traces-244.md](traces-244.md).

## Both PRs together on current main

Both PRs are based on `1c582c82`, so they don't contain #241 (merged on 13 Dec). "Current main" in this heading is main on 13 December, `80bdb884`, which has moved on since. I merged it with #243 and #244 locally and ran the key cases on that build (`73b39761...`). Only `qubes-firewall.sha256` conflicts. Main's file was kept, so its hash doesn't apply.

| Case | Result on main + #243 + #244 |
|---|---|
| `A-238udp-comb`, `AT-238tcp-comb` (#238 point 1) | only DNS to the Qubes DNS addresses left the firewall |
| `B-dnsdown-comb` (#239 point 2, DNS not answering) | nothing but the firewall's own DNS queries left the firewall |
| `F-B-dnsup-comb`, `F-E-dnsup-comb` (#239 point 1, OpenBSD-like netvm) | `evil.example` resolved through the gateway and dropped, `good.example` resolved and allowed |
| `N-nxnodata-comb` (NXDOMAIN and NODATA with SOA) | both rules ignored as no match, traffic passes |
| `B-dnsup-comb`, `E-dnsup-comb`, `C-normal-comb` + reload, `F-C-normal-comb` + reload | same as main |

The base of both PRs still uses the unseeded `Random` that #241 replaced. So on their heads, the NAT and DNS source ports of the firewall repeat the same sequence on every boot (25781, 14816, 54262, ... in the raw logs). On main and on the merged build they differ from boot to boot.

## Where it ran

Bare-metal Qubes OS 4.3.2 (real Xen, no nesting). KSM (Linux memory page merging) was off in dom0 (`/sys/kernel/mm/ksm/run` = 0). Versions from `out/versions.txt`: Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1`, `qubes-core-dom0-linux-4.3.26-1`, `qubes-core-qrexec-dom0-4.3.15-1`, `qubes-db-dom0-4.3.3-1`. Test qubes use the Fedora 44 template (`python3-3.14.10`, `curl-8.18.0`, kernel `6.18.66-2`). dom0 package freshness against latest + security-testing was not re-checked for this run (the host's qubes have no network).

Throwaway qubes, all removed afterwards. Log name suffixes are in parentheses.

- Normal topology: client (`-cli`, 10.137.0.8) -> Mirage firewall (`-fw`, PVH, 64 MB, 10.137.0.7) -> netvm without uplink (`-net`, 10.137.0.6).
- OpenBSD-like topology (README "Configure firewall with OpenBSD-like netvm"): client (`-cli2`, 10.137.0.12) -> Mirage firewall (`-fw2`, `netvm` empty, `kernelopts '--ipv4=10.137.0.10 --ipv4-gw=10.137.0.11'`) <- gateway (`-gw`, a Fedora qube at 10.137.0.11 whose `netvm` is the firewall, in place of the OpenBSD HVM).

The netvm or gateway qube runs `responder.py` to serve:

- DNS on 10.139.1.1:53 over UDP and TCP. It stays silent while `/run/dns-silent` exists, logs every query, and answers:
  - `evil.example` -> 198.51.100.66;
  - `nx.example` -> NXDOMAIN, and `nodata.example` -> no A record, both with an SOA in the authority section;
  - `nxnosoa.example` -> NXDOMAIN without an SOA;
  - any other name -> 198.51.100.7.
- A UDP echo on 198.51.100.7:9999 and HTTP on 198.51.100.7:80.

The three negative-answer names were added to the resolver before `plan3.txt` ran, and no earlier case queries them. `sniff.py` in the same qube records every frame whose source is the firewall's address, so each case shows what actually left the firewall.

Each case (`case.sh`) does this:

1. Set the firewall kernel and the client's rules (`qvm-firewall`).
2. Boot the firewall and the client, and the gateway qube in the OpenBSD-like topology.
3. Run the probes from the client (`client.py`).
4. Save the capture, the resolver log and the firewall console.

`reload.sh` changes the client's rules while the firewall runs. The cases are listed in `scripts/plan.txt`, `scripts/plan2.txt` (main + #243 + #244 merged) and `scripts/plan3.txt` (negative DNS answers). Raw output per case is in `out/<case>/`.

## What was built

Each image was built on a build host with the project's own `Dockerfile`, using the same steps as `build-with.sh` (`podman build`, then `podman run --rm -i -v $PWD:/tmp/orb-build:Z`), from a `git archive` of the commit. Each build's hash was checked against the `qubes-firewall.sha256` of its commit. Commit, then the sha256 of `dist/qubes-firewall.xen`:

- main at the time of the test: `80bdb88499771ed74fbeae001f24b58643a2acbb`, `0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4`, matches the committed `qubes-firewall.sha256`.
- #243 head: `9a2b99edc16e6eb73f38539a0f5c1574d671e48d`, `f6105eb7035b26859347b0bc32d8b648574d66dfa64ad377c4137771565377a8`, matches.
- #244 head: `60482a73b4b182bbca73ad3e4e2f82dfae0b685e`, `25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110`, matches.
- Base of both PRs (= each PR reverted): `1c582c82f6da3516e430b543b884df1d60598baa`, `a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350`, matches.
- main + #243 + #244, merged locally: `b9cb190b` (local test merge, not pushed), `73b397616415024a4fb93b2b7ab1d5c612914acf3a0376795c655e0d045cf4cd`. Only `qubes-firewall.sha256` conflicts, and main's file was kept, so the committed hash is not applicable.

Build logs: `build/logs/` (`build-fw-combined.log` for the local merge), lock files: `build/kernels/*.opam.locked`.

## Not covered

- A real OpenBSD gateway. A Fedora qube stands in for it, and the firewall sees the same thing: a client vif whose address is `--ipv4-gw`.
- A real uplink to the internet, and IPv6.
- Point 2 of #238 (traffic between client qubes, not part of #243).
- Point 3 of #239, which #244 doesn't change. See [question-239-point3.md](question-239-point3.md).

## Files

- `out/<case>/`: `run.txt` (rules, kernel hash, probes, capture summary, resolver log, console excerpt), `reload.txt` where a live rule change ran, `netvm-uplink.txt`/`.pcap` (frames from the firewall), `dns-log.txt`, `fw-console.txt`.
- `traces-243.md`, `traces-244.md`: traces for the two PR comments.
- `scripts/`: the scripts (`plan*.txt` lists every case).
- `build/`: the builds.
- `harness/`: the harness for the question.

<!-- models: mirage/qubes-mirage-firewall#238 -->
## Models used for each step of mirage/qubes-mirage-firewall#238

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification of finding | Claude Fable 5.2 and Gemini 4 Carbon (earlier review records) |
| live test of fix | Claude Opus 5.5 (bare-metal Qubes OS 4.3.2 test of palainp's #243, every step on Opus 5.5, no fallback) |
| fix | palainp (#243, a person, not an AI model) |
| earlier text | Gemini 4 Carbon (original body), Claude Opus 5.5 (later edits) |
| plan | Claude Opus 5.5 (this lane, 16 Dec) |
| plan critique | GPT 6.3 Astra (council round 3) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, then revisions and the round-4 cut text by Claude Opus 5.5 in this lane) |
| text critique | Gemini 4 Neon via ai-gateway (round 1, body), GPT 6.3 Astra (round 2, body), GPT 6.3 Astra (round 4, body), Gemini 4 Neon via ai-gateway (round 4, title) |
<!-- /models: mirage/qubes-mirage-firewall#238 -->

<!-- models: mirage/qubes-mirage-firewall#239 -->
## Models used for each step of mirage/qubes-mirage-firewall#239

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification of finding | Claude Fable 5.2 and Gemini 4 Carbon (earlier review records) |
| live test of fix | Claude Opus 5.5 (bare-metal Qubes OS 4.3.2 test of palainp's #244, every step on Opus 5.5, no fallback) |
| point 3 harness | Claude Opus 5.5 (same lane) |
| fix | palainp (#244, a person); our earlier PR #242 for the same points was closed unmerged, its authoring model is not in the attribution records (unknown) |
| earlier text | Gemini 4 Carbon (original body), Claude Opus 5.5 (later edits) |
| plan | Claude Opus 5.5 (this lane, 16 Dec) |
| plan critique | GPT 6.3 Astra (council round 2) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, then revisions by Claude Opus 5.5 in this lane after the plan round) |
| text critique | GPT 6.3 Astra (round 1 on the body, round 3 on title and body) |
<!-- /models: mirage/qubes-mirage-firewall#239 -->

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
