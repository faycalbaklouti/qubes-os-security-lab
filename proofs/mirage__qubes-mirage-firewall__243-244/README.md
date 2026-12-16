# mirage/qubes-mirage-firewall#243 and #244: end-to-end tests on bare-metal Qubes OS 4.3.2

palainp opened #243 (point 1 of #238) and #244 (points 1 and 2 of #239) on 13 Dec 2026 and asked us to test them. Both fix what they claim in these tests, and the normal-use checks gave the same results as current main.

| PR | Result | Details |
|---|---|---|
| #243 | `specialtarget=dns` with `proto=udp` or `proto=tcp` now only lets DNS to the Qubes DNS addresses on port 53 through; main and the PR's base forward UDP or TCP to any address and port | [243.md](243.md) |
| #244 | `dsthost=` rules resolve behind an OpenBSD-like netvm (`--ipv4-gw`); an unresolved `drop dsthost=` rule drops instead of being skipped | [244.md](244.md) |
| question on #244 (point 3 of #239) | a reply to the firewall's own lookup, not another client's reply, can reach a client when ports collide; very low probability | [question-239-point3.md](question-239-point3.md) |

Evidence tier: live, bare metal, KSM off in dom0. The question on point 3 is answered from the code plus a harness run against the real mirage-nat (not live).

## Where it ran

Bare-metal Qubes OS 4.3.2 (real Xen, no nesting), KSM off in dom0 (`/sys/kernel/mm/ksm/run` = 0). Versions from `out/versions.txt`:
Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1`, `qubes-core-dom0-linux-4.3.26-1`, `qubes-core-qrexec-dom0-4.3.15-1`, `qubes-db-dom0-4.3.3-1`.
Test qubes use the Fedora 44 template (`python3-3.14.10`, `curl-8.18.0`, kernel `6.18.66-2`). dom0 package freshness against latest + security-testing was not re-checked for this run (the host's qubes have no network).

Throwaway qubes, all removed afterwards:

| Topology | Qubes |
|---|---|
| normal | `e2e-mv2t-cli` (client, 10.137.0.8) -> `e2e-mv2t-fw` (Mirage firewall, PVH, 64 MB, 10.137.0.7) -> `e2e-mv2t-net` (netvm without uplink, 10.137.0.6) |
| OpenBSD-like (README "Configure firewall with OpenBSD-like netvm") | `e2e-mv2t-cli2` (client, 10.137.0.12) -> `e2e-mv2t-fw2` (Mirage firewall, `netvm` empty, `kernelopts '--ipv4=10.137.0.10 --ipv4-gw=10.137.0.11'`) <- `e2e-mv2t-gw` (Fedora qube at 10.137.0.11 whose `netvm` is the firewall; it stands in for the OpenBSD HVM) |

The netvm (or the gateway qube) runs `responder.py`: DNS on 10.139.1.1:53 over UDP and TCP (`evil.example` -> 198.51.100.66, `nx.example` -> NXDOMAIN, `nodata.example` -> no A record, both with an SOA in the authority section, `nxnosoa.example` -> NXDOMAIN without an SOA, any other name -> 198.51.100.7; silent while `/run/dns-silent` exists; every query is logged), a UDP echo on 198.51.100.7:9999 and HTTP on 198.51.100.7:80. The three negative-answer names were added to the resolver before `plan3.txt` ran; no earlier case queries them. `sniff.py` in the same qube records every frame whose source is the firewall's address, so each case shows what actually left the firewall.

Each case (`case.sh`): set the firewall kernel, set the client's rules with `qvm-firewall`, boot the firewall (and the gateway qube for the OpenBSD-like topology) and the client, run the probes from the client (`client.py`), then save the capture, the resolver log and the firewall console. `reload.sh` changes the client's rules while the firewall runs. The cases are listed in `scripts/plan.txt`, `scripts/plan2.txt` (main + #243 + #244 merged) and `scripts/plan3.txt` (negative DNS answers); raw output per case is in `out/<case>/`.

## What was built

Each image was built on a build host with the project's own `Dockerfile`, using the same steps as `build-with.sh` (`podman build`, then `podman run --rm -i -v $PWD:/tmp/orb-build:Z`), from a `git archive` of the commit. Each build's hash was compared with the `qubes-firewall.sha256` committed at that commit.

| Image | Commit | sha256 of `dist/qubes-firewall.xen` | Matches the committed `qubes-firewall.sha256` |
|---|---|---|---|
| current main | `80bdb88499771ed74fbeae001f24b58643a2acbb` | `0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4` | yes |
| #243 head | `9a2b99edc16e6eb73f38539a0f5c1574d671e48d` | `f6105eb7035b26859347b0bc32d8b648574d66dfa64ad377c4137771565377a8` | yes |
| #244 head | `60482a73b4b182bbca73ad3e4e2f82dfae0b685e` | `25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110` | yes |
| base of both PRs (= each PR reverted) | `1c582c82f6da3516e430b543b884df1d60598baa` | `a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350` | yes |
| main + #243 + #244, merged locally (only `qubes-firewall.sha256` conflicts; main's file kept) | `b9cb190b` (local test merge, not pushed) | `73b397616415024a4fb93b2b7ab1d5c612914acf3a0376795c655e0d045cf4cd` | not applicable |

Build logs: `build/logs/` (`build-fw-combined.log` for the local merge), lock files: `build/kernels/*.opam.locked`.

## Both PRs together on current main

Both PRs are based on `1c582c82`, so they don't contain #241 (merged on 13 Dec). I merged current main, #243 and #244 locally (only `qubes-firewall.sha256` conflicts; main's file was kept, so its hash doesn't apply) and ran the key cases on that build (`73b39761...`):

| Case | Result on main + #243 + #244 |
|---|---|
| `A-238udp-comb`, `AT-238tcp-comb` (#238 point 1) | only DNS to the Qubes DNS addresses left the firewall |
| `B-dnsdown-comb` (#239 point 2, DNS not answering) | nothing but the firewall's own DNS queries left the firewall |
| `F-B-dnsup-comb`, `F-E-dnsup-comb` (#239 point 1, OpenBSD-like netvm) | `evil.example` resolved through the gateway and dropped, `good.example` resolved and allowed |
| `N-nxnodata-comb` (NXDOMAIN and NODATA with SOA) | both rules ignored, traffic passes |
| `B-dnsup-comb`, `E-dnsup-comb`, `C-normal-comb` + reload, `F-C-normal-comb` + reload | same as main |

The base of both PRs still uses the unseeded `Random` that #241 replaced, so on their heads the firewall's NAT and DNS source ports repeat the same sequence on every boot (25781, 14816, 54262, ... in the raw logs). On main and on the merged build they differ from boot to boot.

## Not covered

A real OpenBSD gateway (a Fedora qube stands in for it; the firewall sees the same thing, a client vif whose address is `--ipv4-gw`), a real uplink to the internet, IPv6, and point 2 of #238 (traffic between client qubes, not part of #243). Point 3 of #239 is not changed by #244; see [question-239-point3.md](question-239-point3.md). dom0 package freshness against latest + security-testing was not re-checked.

## Files

`out/<case>/`: `run.txt` (rules, kernel hash, probes, capture summary, resolver log, console excerpt), `reload.txt` where a live rule change ran, `netvm-uplink.txt`/`.pcap` (frames from the firewall), `dns-log.txt`, `fw-console.txt`. Traces for the two PR comments: `traces-243.md`, `traces-244.md`. Scripts: `scripts/` (`plan*.txt` lists every case). Builds: `build/`. Harness for the question: `harness/`.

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
