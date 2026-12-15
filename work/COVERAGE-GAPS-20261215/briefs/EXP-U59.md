# EXP-U59: Net and firewall qubes on minimal and Whonix templates: do client rules hold under traffic and failure

| Field | Value |
|---|---|
| Rank | 5 |
| Coverage table rows | 69, with 47, 48 and 51 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | perf2bm (bare metal, KSM off; throwaway uplink, firewall and client qubes, templates installed for the lane and removed after), a standing nested lab that has Whonix installed (aws4 lab1 or e2e1 lab2/lab3) for the sys-whonix part |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U55, EXP-U56, EXP-U58, EXP-U60; shares perf2bm with EXP-U62 (different lock) and must not overlap EXP-U57's reboots there |

## Why it matters

The documentation explains how to build service qubes such as sys-net and sys-firewall from minimal templates, and many users do. Whonix users route their anon qubes through sys-whonix. A firewall qube that forwards traffic its clients' rules forbid, or forwards before its rules are loaded, leaks.

EXP-U40 (14 Dec) built firewall qubes from fedora-44-minimal and debian-13-minimal with exactly the packages the documentation names. `qubes-firewall`, `qubes-iptables` and `qubes-network` came up and the client tables were loaded, but the traffic check was inconclusive: the uplink saw no packet from the client in either run, allowed ones included. The failure cases were measured on full templates only: EXP-U27-02 (forwarding while `qubes-firewall` failed to start: fedora-44-xfce, and debian-13-xfce in EXP-U40) and EXP-11352-ORDER (start-up and shutdown order, 77 bare-metal runs). The Whonix 18 templates were never inventoried (EXP-U7 noted it; EXP-U40 left them out of scope).

The attacker is a compromised client qube; for Whonix, a compromised anon qube that tries to reach the network without Tor. The boundary is client to firewall qube to uplink.

## Already covered (read first, don't repeat)

- `R/EXP-U40/` (`minimal-templates.md`, `net-counts.md`, `difference-tables.md`, `reruns/net/`, `lab/`) and `R/EXP-U40-ver/`.
- EXP-U6 (ruleset walk, EXP-U6-01), EXP-U27 and EXP-U27-ver (02 is part of qubes-issues#2248), EXP-11352-ORDER and EXP-11352-ORDER-ver (`ANSWER.md`, the 18 cases), L4-e2e-net, IF5.
- Whonix: ledgers s8, e1, e2; EXP-U15 and EXP-U15-ver; L5b.

## Scope

1. Firewall and net qubes from fedora-44-minimal and debian-13-minimal with only the packages `minimal-templates.rst` names (`qubes-core-agent-networking`, plus `iproute` on Fedora); the units and nft rulesets of `qubes-core-agent-networking` at the shipped versions.
2. sys-whonix (whonix-gateway-18) as the firewall qube for whonix-workstation-18 qubes, with `whonix-firewall`.
3. Inventories of whonix-gateway-18 and whonix-workstation-18 in EXP-U40's difference-table format; debian-12-xfce and fedora-44-gnome if time allows.

## Method

1. On perf2bm: an uplink qube running tcpdump, one firewall qube per template, a client with `qvm-firewall` rules (one allowed host and port, DNS, drop the rest). Start with a control: allowed traffic must show up in the uplink capture before any blocked count means anything. That is the gap that made EXP-U40's check inconclusive.
2. Steady state: allowed and blocked counts for TCP, UDP, ICMP and DNS, IPv4 and IPv6.
3. Failure cases from EXP-U27-02 and EXP-11352-ORDER on the minimal templates: `qubes-firewall` failing at start, a firewall-qube restart with clients connected, a client starting while its firewall qube boots, a forced shutdown.
4. Whonix on the standing lab: an anon qube sends clearnet TCP, UDP and DNS; count every packet that leaves sys-whonix that isn't Tor traffic, in steady state and with `qubes-firewall` or `whonix-firewall` failing at start.
5. Parity on whonix-workstation-18: EXP-U12-01 (`qvm-open-in-vm` runs `.desktop` files), listening sockets, mandatory access control, `drop_unsolicited_na` (EXP-U40-03).

## Expected proof

Counts per case and template, with the captures and boot_ids. Three arms for any fix. A leak of traffic the client's rules forbid, or of Whonix traffic outside Tor, is a security finding with its four grounds. Parity differences without a leak become tracker notes.

## Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. EXP-U40 and EXP-11352-ORDER were written by Opus. A Gemini finder writes fresh capture scripts instead of re-running the ones whose control failed, and Opus, which knows the earlier cases, verifies them.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u59-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U59/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U59 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
