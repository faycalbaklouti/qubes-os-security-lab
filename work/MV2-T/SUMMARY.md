# Lane MV2-T: end-to-end tests of palainp's own fixes for our Mirage reports (13 Dec 2026)

palainp replaced two of our PRs with his own fixes and asked us, in his PR bodies, to test them. All three of his PRs fix what they claim on bare-metal Qubes OS 4.3.2, and the normal-use checks match current main. Nothing was posted: five judge-queue items carry the planned comments.

| PR (head tested) | What he asked | Result | Proof |
|---|---|---|---|
| mirage/qubes-mirage-firewall#243 (`9a2b99ed`) | does it resolve #238 in our case | yes for point 1: with `specialtarget=dns` + `proto=udp`/`tcp`, only DNS to the Qubes DNS addresses on port 53 leaves the firewall; main and the PR's base forward UDP/TCP to any address and port | [243.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/243.md) |
| mirage/qubes-mirage-firewall#244 (`60482a73`) | try it against #239, and is point 3 a client-to-client leak | points 1 and 2 fixed (OpenBSD-like netvm resolves `dsthost=`; unresolved drop rules drop); point 3 answered: the leak goes from the firewall's own lookup to one client, never client to client, very low probability | [244.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/244.md), [question](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/question-239-point3.md) |
| palainp/qubes-mirage-dnshole#14 (`db3cdc8d`) | test it and check #12 is fixed | both points fixed, in deny and `--pass=true` modes | [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/08047201c706a216017d33145d4b82902788787a/proofs/palainp__qubes-mirage-dnshole__14/README.md) |

Firewall proof index: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/README.md (tracker commit `66c4a7f`); dnshole proof: tracker commit `0804720`.

## Builds (aws2, project Dockerfiles, same steps as `build-with.sh`)

Every image matches the `.sha256` committed at its commit (`build/logs/builds.summary`, `build/kernels.sha256`, full logs `build/logs/build-*.log`):

| Image | Commit | sha256 | committed hash |
|---|---|---|---|
| firewall main | `80bdb884` | `0c3a2aa7...` | match |
| firewall #243 | `9a2b99ed` | `f6105eb7...` | match |
| firewall #244 | `60482a73` | `25498b1b...` | match |
| firewall base of both PRs (revert arm) | `1c582c82` | `a2be6be5...` | match |
| firewall main + #243 + #244, local merge (only `qubes-firewall.sha256` conflicts) | `b9cb190b` | `73b39761...` | n/a |
| dnshole main (= #14 base, revert arm) | `2ea93b74` | `59ae6ee6...` | match |
| dnshole #14 | `db3cdc8d` | `ecd2a971...` | match |

## Where it ran

perf3bm dom0 (bare metal, boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`, KSM off: `ksm_run: 0`), Xen 4.19.6-7, dom0 kernel 6.18.66-2, qubes-core-dom0 4.3.53; Fedora 44 test qubes (`e2e/fw/out/versions.txt`, `e2e/dh/out/versions.txt`). Throwaway qubes `e2e-mv2t-*` and kernel dirs `/var/lib/qubes/vm-kernels/e2e-mv2t-*` only; no dom0 package, qubesd, policy or global-pref change, so `/root/e2e/LOCK` was not needed (BRIEF "perf2bm locks, refined"). dom0 package freshness against latest + security-testing not re-checked (no network for qubes there).

## Results, with the files behind them

- #243, #238 point 1: `e2e/fw/out/A-238udp-{main,pr243,base}/run.txt` (main and base forward UDP to 198.51.100.7:9999, :53 and 10.139.1.1:9999; #243 only DNS to 10.139.1.1/.2:53), `AT-238tcp-*` (same for TCP). Regression on #243: `C-normal-pr243` (+`reload.txt`), `D-dnsonly-pr243`, `P-ports-pr243`, `B-dnsup-pr243`, `E-dnsup-pr243`, all equal to main.
- #244, #239 point 1 (OpenBSD-like netvm: firewall `netvm=''`, `--ipv4=10.137.0.10 --ipv4-gw=10.137.0.11`, Fedora gateway qube standing in for OpenBSD): `F-B-dnsup-{main,pr244,base}` (main/base: `No uplink interface`, rule skipped, SYNs to 198.51.100.66 forwarded; #244: lookup through the gateway, dropped), `F-E-dnsup-*` (main/base: accept rule skipped, everything dropped; #244: good.example allowed).
- #244, #239 point 2: `B-dnsdown-{main,pr244,base}`, `F-B-dnsdown-{main,pr244}` (main/base forward the SYN to the blocked address after the lookup timeout; #244 logs `Could not resolve 0 evil.example drop, dropping the packet` and drops).
- #244, negative answers: `N-nxnodata-{main,pr244,comb}`, `F-N-nxnodata-{main,pr244}` (NXDOMAIN and NODATA with an SOA: rule ignored, traffic passes, as palainp intends), `N2-nosoa-{main,pr244}` (NXDOMAIN without an SOA: ocaml-dns returns `Msg`, #244 drops everything). A first N run used a resolver without SOA records and is kept apart in `e2e/fw/out-superseded/`.
- #244 regression: `C-normal-pr244`, `F-C-normal-pr244` (both with `reload.txt`), `B-dnsup-pr244`, `E-dnsup-pr244`, `E-dnsdown-pr244`, all equal to main.
- Both PRs merged on main: `*-comb` cases (plan `e2e/fw/plan2.txt`), same results as the PR heads.
- Question on point 3 of #239: `harness/logs/nat-harness.log` (real mirage-nat 3.1.0 from the main build's duniverse; harness tier, not live) and `proof/mirage__qubes-mirage-firewall__243-244/question-239-point3.md`.
- dnshole #14: `e2e/dh/out/{main,pr14,main-pass,pr14-pass}/` (`run.txt` probe results, `uplink.txt` what reached the netvm, `dnshole-console.txt`). main: `3b_sport53111_blocked_reused` -> `198.51.100.99` and the spoofed queries reach the netvm; #14: `127.0.0.1` and `Incorrect source IP 10.137.0.250 ... (dropping)`; `--pass=true` shows the same bypass on main (`93.184.215.14`) and the fix on #14.

## Judge queue (`/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/`)

| Item | Target | Planned text |
|---|---|---|
| `MV2-T-mirage-firewall-243-comment.json` | mirage/qubes-mirage-firewall#243 | `drafts/mirage__qubes-mirage-firewall__243/comment.md` |
| `MV2-T-mirage-firewall-244-comment.json` | mirage/qubes-mirage-firewall#244 | `drafts/mirage__qubes-mirage-firewall__244/comment.md` (includes the answer to his question) |
| `MV2-T-mirage-dnshole-14-comment.json` | palainp/qubes-mirage-dnshole#14 | `drafts/palainp__qubes-mirage-dnshole__14/comment.md` |
| `MV2-T-mirage-firewall-242-close.json` | mirage/qubes-mirage-firewall#242 | `drafts/mirage__qubes-mirage-firewall__242/close.md` (post and close only after the #243/#244 comments) |
| `MV2-T-mirage-dnshole-13-close.json` | palainp/qubes-mirage-dnshole#13 | `drafts/palainp__qubes-mirage-dnshole__13/close.md` (post and close only after the #14 comment) |

Each comment leads with the answer for his case, shows the key before/after lines, folds the verbatim traces (42-55 KB per comment, under GitHub's limit), links the proof and ends with `Written with AI assistance.` The texts still need the independent clarity judgement. After queueing, the five PRs were re-read through the API at 16:41Z: the heads are the tested ones and each PR has 0 comments (`pr-state.txt`).

## Incidents and notes

- dnshole run 1 (`e2e/dh/out-run1-captures-missed/`, `e2e/dh/RUN1-NOTE.txt`): its captures started after the probe because qrexec waited on the sniffer's stdout (the same flaw is in lane MV2's `run_dnshole.sh`, which explains why that earlier record's captures missed the probes). I then replaced the script file while bash was still reading it, so run 1 ended with a syntax error after its last pass and its cleanup trap removed the dnshole qubes. The rerun (`run_dnshole2.sh`, published) has working captures, and its probe results are identical to run 1.
- On the PR heads (base `1c582c82`, before #241) the NAT and DNS source ports repeat the same sequence on every boot; on main and the merged build they don't. This confirms #241 live and needs nothing from palainp, because merging brings #241 in.
- Cleanup (`cleanup-check.txt`): no `e2e-mv2t` qubes, domains or kernel dirs left on perf3bm, no suspended dm devices, KSM still off; logs stay in `/root/e2e/MV2-T/` (2.4 MB). The aws2 build trees (1.6 GB) were removed, and its kernels, logs and clones (35 MB) were kept.
- Claims: `mirage/qubes-mirage-firewall#238`, `#239` and `palainp/qubes-mirage-dnshole#12` were added to `ISSUE-FIX-CLAIMS.txt` under flock (no earlier claims).
- Model: every step was run on Claude Opus 5.5 (`anthropic/claude-opus-5-5`); no refusals and no fallback.

## Open

- The five judge items are waiting to be posted.
- Not tested: a real OpenBSD gateway (a Fedora qube stands in for it), a real uplink, IPv6, the dnshole notification popup and `--subdomains=true`.
- Not fixed by these PRs: point 2 of #238 (palainp proposes a separate PR) and point 3 of #239 (he said it needs more time).
