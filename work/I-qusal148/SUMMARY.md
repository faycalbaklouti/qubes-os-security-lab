# Lane I: ben-grande/qusal#148 review answers (2026-12-12)

PR head before: `ade68792aa`. PR head now: `5d329b7a16` (one signed, amended commit, pushed with `--force-with-lease` against `ade6879`). Base: upstream `main` `ec65bd82`.

## What the review found, checked in code

1. SshAgent opcode filter: ben suggested a proxy filter belongs upstream (Debian/Fedora). Dropped from the PR (`qusal.SshAgent` and README back to `main`). Reply: https://github.com/ben-grande/qusal/pull/148#discussion_r4897693633
2. qvm-wireguard endpoint: ben is right that a compromised `sys-wireguard` can still pick its own single endpoint. The check only keeps the dom0 rule to one host and one port (old code turned `Endpoint = 0.0.0.0/0:1-65535` into `add accept dsthost=0.0.0.0/0 dstports=1-65535`; qubesadmin `DstHost`/`DstPorts` accept both). The literal `0.0.0.0` filter was a no-op (a bare `0.0.0.0` is a /32) and was removed; hostnames now must be lowercase, as `qvm-firewall` requires, so a bad host fails before the qube is paused. Reply: https://github.com/ben-grande/qusal/pull/148#discussion_r4897693727
3. audiovm `pre-` events. Two findings:
   - Our PR head was broken: `+property-pre-set:audiovm` etc. contain `:`, which qrexec policy rejects (`qubes-policy-lint` on the live 4.3 dom0 and the parser at `qubes-core-qrexec` `71d1121`: "argument contains invalid characters: (':',)"), so the installed sys-audio / sys-usb policy file would not have parsed. qubesd queries `+property-set_audiovm` (`:` replaced by `_`, `qubes/ext/admin.py`). Fixed.
   - Denied events are not logged or notified: `AdminExtension.policy_allows()` catches `AccessDenied` and returns False. Live check on the lab dom0 (qubes-core-dom0 4.3.53, qrexec 4.3.15) found no journal lines for filtered events.
   - The `pre-` events ARE needed (live): core-admin's `property-set:audiovm` handler (`qubes/ext/audio.py`) swaps the `audiovm-<name>` tag before the event is filtered, so when a qube leaves the audio qube, only `property-pre-set:audiovm` still matches `@tag:audiovm-<audiovm>`. Live run, `admin.Events` subscribed as source `lanei-aud` on qubesd's socket: rules set+reset only -> 1 event (`property-set` newvalue=lanei-aud); with pre- rules -> also `property-pre-set` newvalue=dom0. `qvm-start-daemon` uses that event to stop the qube's `pacat-simple-vchan` (source reading, not run). So kept all four, with `_`. Reply: https://github.com/ben-grande/qusal/pull/148#discussion_r4897693808
4. `50-sys-wireguard-var`: unchanged, no reply.

PR title/body updated to the current branch (1672 bytes): https://github.com/ben-grande/qusal/pull/148 . `Fixes #147` became `Related to #147` since the SshAgent item is no longer fixed here.

## Tests (output: test-output.txt)
- pytest `tests/test_qvm_wireguard.py` (stub qvm-* tools, real awk): main 9 failed / 2 passed; old head 1 failed (uppercase host) / 10 passed; new 11 passed.
- shellcheck 0.9.0: clean on qvm-wireguard and 50-sys-wireguard-var.
- Policy render (jinja2) + qrexec parser: main OK (no property rules), old head ERROR (`:`), new OK with the four `_` rules, sys-audio and sys-usb.
- nft 50-sys-wireguard-var without DNS= in a netns: main loads `custom-dnat drop`; new loads 4 `iifgroup 2 {udp,tcp} dport 53 drop` rules in ip/ip6 custom-forward.
- Live dom0: live-audiovm-events3.log (script live-audiovm-events2.sh). Throwaway qubes lanei-aud/lanei-cli and the temporary policy file were removed (cleanup line in log). A first attempt to start a qube failed (libxl under load); no qube was started in the final run.

Evidence tiers: harness (pytest, parser, nft netns), live dom0 (event delivery and logging), source reading (qvm-start-daemon cleanup effect). Not tested with a real WireGuard qube or a running audio qube.

## Proposed tracker edits (not committed)
- 62-HIGH-SIBLING row 4 (qusal qvm-wireguard, "HIGH, VPN kill switch bypass"): the maintainer correctly notes a compromised sys-wireguard can already choose any single endpoint, so the extra gain of the accept-all rule is small. Suggest downgrading to hardening/LOW and saying so.
- 62-HIGH-SIBLING row 8 (qusal.SshAgent): not in the PR any more; maintainer wants a filter upstream in distro packaging.
- Patch bundle `53-qusal-ssh-agent-wireguard-and-policy-v2.diff` and issue #147 item 4 used `:` in policy arguments, which does not parse; the working version is `qusal-pr148-5d329b7.patch` in this lane dir.

## Update 12:00 UTC: end-to-end run of qvm-wireguard blocked

- New rule (12 Dec): a PR needs an end-to-end run, with its traces in the description. I tried to run the real `qvm-wireguard` (upstream main vs PR head) in the lab dom0 against a throwaway qube `lanei-wg` (script: `proof/live-dom0-qvm-wireguard.sh`).
- Attempt 1: `qvm-start` failed ("libxenlight failed to create new domain", host load about 45-50).
- Attempt 2: I sent the script as one line of about 6 KB, and the hvc1 console stopped answering. I sent Ctrl-C and it recovered at about 10:13. Cleanup ran: no lanei-* qubes and no /tmp/lanei* files in dom0 (checked 10:16).
- Attempt 3 (76-column heredoc) was cut off during transfer. Since then the hvc1 console gives no output at all, not even for a bare newline (11:59 UTC). The qemu process (pid 3815263, running since 11 Dec 09:57) is still up. Sending `B64EOF` and Ctrl-C got no answer, so I stopped sending anything to the console. I did not reset anything.
- Possible leftover from attempt 3: `/tmp/lanei-wg.sh.gz` in dom0 (the script never finished transferring, so no qube was created). Not re-checked because the console is silent.
- Result: PR #148 is live-tested only for the audiovm policy (event delivery on a real 4.3 dom0). `qvm-wireguard` and a running audio qube are not tested end to end. Under the new rule the PR should be a draft until that run exists. Converting it to draft is outside this lane, so it is your call.
- Proof files ready for you to publish (`proof/` in the lane dir): harness-tests.txt, test_qvm_wireguard.py, run-all.sh, live-dom0-audiovm-events.txt and .sh, live-dom0-qvm-wireguard.sh (not run yet), qusal-pr148-5d329b7.patch.
- I have not updated the PR description again. It still needs the end-to-end traces, an independent clarity review, and the published proof link.

## Update 12:20 UTC: end-to-end run done on bare-metal dom0 (perf2bm)

Environment: Qubes OS 4.3.2 dom0 on bare metal, KSM off, qubes-core-dom0 4.3.53, core-admin-client 4.3.36, qrexec 4.3.15, xen 4.19.6-7. Main `ec65bd82` vs PR head `5d329b7a`, real files from both trees, throwaway qubes `e2e-I-*` (all removed; `/root/e2e/I` removed).

| Check | main | PR |
|---|---|---|
| qvm-wireguard, `vpn.example.com:51820` (regression) | single-host rules | same |
| qvm-wireguard, `0.0.0.0/0:1-65535` | accept ANY host udp/tcp 1-65535 | refused, firewall unchanged |
| qvm-wireguard, no-space / IPv6 endpoint | "not found" / `ip: unbound variable` | single-host rules |
| audio qube admin.Events, qube joins then leaves | no events | property-set on join, property-pre-set on leave |
| netvm without DNS= (50 + real 60-sys-wireguard-nat), client ping; forwarded TCP/443, UDP/53 | 0/2; 0, 0 (main drops ALL client traffic) | 2/2; 3, 0 |

Proof published: tracker `51103dc`, https://github.com/faycalbaklouti/qubes-os-security-lab/blob/51103dc909fda630eb0a2998ebdc94a9849409ba/proofs/ben-grande__qusal__148/README.md
Planned body (for the clarity judge; not posted): `planned-body.md` in this lane dir (17 KB; table visible, 4 folds).

Incidents on perf2bm (please note):
- My first policy file was named `29-e2e-I.policy`. qrexec rejects uppercase file names ("invalid filename"), which made every policy evaluation on the host fail while the file existed, twice for about 10 s (around 12:05:23-12:05:34 and 12:09:14-12:09:24 UTC). Other lanes' calls failed in that window (seen: admin.vm.Kill disp7031, Create.DispVM e2e-l1-dvm, Remove disp3358). Renamed to `29-e2e-i.policy` for the final run. Lane rules and BRIEF should say: policy file names must be lowercase.
- At 12:04 the host had a test build `qubes-core-dom0-4.4.1 (l1pr1007)` installed by another lane. With it, `qvm-firewall del --rule-no 0` after `reset` (which qusal's qvm-wireguard does) fails: `ProtocolError: expected payload`. Cause: core-admin `main` commit 0843cf91 (by Ben Grande, not in release4.3) rejects an empty payload for `admin.vm.firewall.Set`, so deleting the last firewall rule fails on Qubes 4.4 / core-admin main. That breaks qusal's qvm-wireguard (on main and on this PR) and any `qvm-firewall del` of the last rule on 4.4. Not posted anywhere; worth a separate check by another lane.
- qubesd was restarted by other lanes during my runs; parts were rerun until each finished on stock 4.3.53.

Not covered: real WireGuard tunnel, `55-sys-wireguard-tunnel`, running audio qube with qvm-start-daemon, sys-usb copy of the policy live.
