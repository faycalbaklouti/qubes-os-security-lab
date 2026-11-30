# Adversarial verification: advisories/01-in-qubes-threat-model-qsb (2026-11-29)

> **Second review pass (30 November 2026):** this is a first-pass review, kept unchanged as a record. Several of its statements were later refuted or downgraded, for example coverage claims, "no remaining blockers" statements and many severity ratings. The current decision for every claim is in the [second-pass ledger](adversarial-review/07-second-pass-hostile-review.md).

Stance: hostile Qubes Security Team review. Read all 8 advisories, WORKAROUNDS.md (as rewritten 23:19), each linked patch, and base source via `git show main:` and release tags. Read-only checks run: real qrexec policy engine, real nftables in a throwaway netns, base qmemman `algo.py`, socat, asyncio. No exploit code.

QSB test applied: an untrusted qube must gain a confidentiality/integrity breach across a qube or dom0 boundary. The Qubes XSA tracker says it does "not classify mere denial-of-service (DoS) attacks as" affecting Qubes security (qubes-os.org/security/xsa). Actions by the dom0 user, or by root inside the qube that is harmed, are not attacker actions.

## Bottom line
- 38 verdict rows cover every finding: 2 REFUTED, 17 DOWNGRADED, 7 CONFIRMED, 11 CONFIRMED_WITH_CAVEAT, 1 UNVERIFIED.
- All 11 audited tracker patches are identical to their fix branches (patch-id match). Patches linked from no 01 advisory (admin-client, agent rpc, linux-utils, salt, libvirt, kernel, stubdom, gui-agent) were not audited.
- Only 3 look QSB-grade: split-gpg stack write (04-F1), split-gpg `--trusted-key` (04-F2), stale clipboard injection (03-F1). All three are source-confirmed; none was exploited end to end.
- Every HIGH is overstated. 01 is MEDIUM at most; 02 is dom0-user misconfiguration hardening.
- Two patches have real defects (firewall F2 fix, split-gpg2 drain). No patch exists for gui-daemon.
- WORKAROUNDS.md is not safe to publish: one headline workaround is a no-op, one weakens default policy, several self-checks give wrong answers.

## Per-finding verdicts
Placement: 01 = keep, 02 = outside-threat-model-worth-fixing, 03 = community-vpn-guides.

### 01-HIGH firewall (claimed HIGH; patch `qubes-core-agent-linux-firewall-leaks.patch`)
| # | Verdict | Place | Evidence |
|---|---|---|---|
| F1 stop deletes tables | DOWNGRADED (MEDIUM) | 01 | Real: `cleanup()` deletes both tables, base `ip qubes forward` is policy accept. Needs root in the firewall qube. "Package upgrade try-restart" is false: deb uses `--no-restart-on-upgrade`, rpm has only `%preun`, Arch only enables. The "LIVE REPRODUCED" block contains F9 output only; no F1 output in the advisory or the patch evidence files. A crash appears to skip cleanup (it is called after the loop, not in a finally). |
| F2 user-script rc ignored | DOWNGRADED (LOW) | 02 | Real (`subprocess.call`), but it is the admin's own script. |
| F3 IPv6 past IPv4-only VPN | DOWNGRADED | 03 | IPv6 is off by default; configuration guidance. |
| F4, F5, F8 forum guides | DOWNGRADED (misfiled) | 03 | Not Qubes code. Guide text was out of scope, not assessed. |
| F6 nmhook ignores `down` | DOWNGRADED (functional) | 02 | Stale DNS DNAT only. Without a killswitch everything already leaks; with one, DNS is dropped. |
| F7 flowtable | DOWNGRADED (LOW) | 03 | `firewall.py:638-642` already deletes conntrack entries for newly blocked flows; only user-added rules are affected. |
| F9 ipv6-disabled.nft never loaded | CONFIRMED (LOW) | 02 | `"$ipt" = "ip6tables"` can never be true. No cross-qube impact shown. |

Patch audit: F1 fix works (netns: after `cleanup()` forward stays policy drop, `init()` re-runs cleanly). F2 fix is defective: with the F9 fix in the same patch, an IPv6-disabled qube (the default) has no `ip6 qubes custom-forward`, so the two-rule transaction fails atomically (rc=1 reproduced), the IPv4 drop is never added, `RuleApplyError` escapes before READY, and `Restart=on-failure` re-runs user scripts every 5 s. On IPv6-enabled qubes the rule is appended on every restart and never removed. It also writes into `custom-forward`, which the nft file reserves for end users, and cuts networking for anyone whose script returns non-zero. Tests mock `run_nft`; not re-runnable here (no `qubesdb` module). Advisory embeds a raw `base64 -d | bash` line; remove it.

### 02-HIGH Whonix (claimed HIGH; patch `qubes-core-admin-addon-whonix.patch`)
| # | Verdict | Place | Evidence |
|---|---|---|---|
| W1 clearnet NetVM allowed | DOWNGRADED (hardening) | 02 | Requires the trusted dom0 user to set it. No attacker path. |
| W2 gateway fail-open | DOWNGRADED | 02 / Whonix | The drop-in is fully commented out with an upstream TODO naming this gap. On failure `enable-firewall` does install drop-all; open only if nft itself fails or the unit is masked. No patch. |
| W3 `@dispvm` rule | DOWNGRADED (LOW) | 02 | Real engine: with a clearnet `default_dispvm` base policy offers it as default ask target. Needs dom0 misconfiguration plus the user accepting the prompt. |
| W4 tags on feature-set | DOWNGRADED (LOW) | 02 | Real; only the manual `qvm-features` path, until qubesd restarts. |
| W5 inherited `whonix-gw` | CONFIRMED_WITH_CAVEAT | 02 | `.features.get` ignores template inheritance. Traffic still goes through Tor. |

Patch audit: correct. Real engine confirms the W3 rule denies the clearnet case; side effect: explicit `@dispvm:<anon dvm>` changes from deny to ask. NetVM guard covers set and reset (`net.py:564-580` re-fires pre-set). Gap: a global `default_netvm` change fires only `property-reset` (`app.py:2025-2035`), so a running workstation on default NetVM switches unguarded. Proof label overstated: 4/4 pass (re-run) but use FakeVM/FakeApp, call handlers directly, and W3 greps policy text.

### 03-MEDIUM gui-daemon (no patch: `qubes-gui-daemon.patch` missing, branch has only uncommitted work)
| # | Verdict | Place | Evidence |
|---|---|---|---|
| F1 stale clipboard injection | CONFIRMED_WITH_CAVEAT | 01 | Source in main and v4.3.19: paste clears with the pasting daemon's last copy time; `clipboard_requested` never expires. Needs an earlier user copy on the attacker qube and a second paste without a new copy. No runtime repro seen. |
| F2 dom0 memory leak | CONFIRMED (DoS only) | 02 | Discard path returns without `free` (main 1374-1380, v4.3.19 1293-1299). |
| F3 >10 MB image exit | DOWNGRADED | 02 | Image clipboard is absent in v4.3.19, so Qubes 4.3.2 is not affected. |
| F4 icon-receiver exit | CONFIRMED_WITH_CAVEAT (LOW) | 02 | `ICON_MAXSIZE=2048`, exit on xcb error. X request-size math not re-run. Cosmetic. |
| F5-F8 | CONFIRMED_WITH_CAVEAT | 02 | Only the name regex was checked (dots are legal in names). Rest unverified. |

### 04-MEDIUM split-gpg (patches split-gpg, split-gpg2, gpg-sign)
| # | Verdict | Place | Evidence |
|---|---|---|---|
| F1 `multiplex.c` pointer arithmetic | CONFIRMED_WITH_CAVEAT | 01 | `(&untrusted_hdr)+total_read_len` in `process_in`, reached in the vault via `process_io(0,1,..)`. Exploitability not shown; fortified builds abort; harness built with `-U_FORTIFY_SOURCE`. |
| F2 `--trusted-key` persistence | CONFIRMED_WITH_CAVEAT | 01 | Option is in the allow-list. GnuPG persistence taken from the evidence file, not re-run. |
| F3 split-gpg2 filter bugs | CONFIRMED (LOW) | 02 | All five match source. |
| F4 gpg-sign case folding | CONFIRMED_WITH_CAVEAT (LOW) | 02 | Affects deny-list policies only; allow-lists are safe. |

Patch audit: split-gpg correct (EINTR retry is safe; exit is driven by `process_out`); it also bans tofu trust models. split-gpg2 regression: `command_BYE` closes, then the new `drain()` raises `ConnectionResetError` (reproduced), caught by `except BaseException`, so every clean session logs an ERROR traceback and closes twice. gpg-sign: removes folding that upstream documents in code; lowercase callers under wildcard policy now get exit 16.

### 05-MEDIUM core-admin (patches appeared 23:17; advisory still says "running")
| # | Verdict | Place | Evidence |
|---|---|---|---|
| F1 qmemman meminfo | CONFIRMED (DoS only) | 01 if DoS is accepted, else 02 | Reproduced on base `algo.py`: 306+ digits raise `OverflowError`; `balloon()` and `balance()` both raise with one poisoned domain. Same parser in v4.3.44. |
| F2 cyclic block parent | CONFIRMED_WITH_CAVEAT (DoS) | 02 | Recursion is in source; qubesd effects not reproduced. |
| F3 vm-update nan | CONFIRMED_WITH_CAVEAT (DoS) | 02 | `float()` accepts nan/inf; tqdm abort not reproduced. |
| F4 ConnectTCP octal | DOWNGRADED | 02 | Mechanism is right (bash 022 = 18, socat connects to 22). But this script is the dom0 copy (`core-dom0.spec`); qubes use a `/dev/tcp/127.0.0.1` symlink and libqrexec `validate_port` rejects leading zeros. Only dom0-target policies. |
| F5 property `=` injection | UNVERIFIED | 02 | Not checked. Not fixed: `device_protocol.py` is unchanged by the patch. |

Patch audit: F1-F4 hunks are correct. The core-admin patch touches 13 files; 9 are outside this advisory's five findings and were not audited. Not minimal.

### 06-MEDIUM qubesdb (claimed MEDIUM; real level LOW hygiene)
| # | Verdict | Place | Evidence |
|---|---|---|---|
| F1 empty RM path "heap underflow" | REFUTED | 02 | Sole caller passes `hdr->path`, which follows `uint8_t type` in `struct qdb_hdr`; `path[-1]` reads `hdr.type`. The ASan hit exists only because the harness calls `qubesdb_remove(strdup(""))` directly. |
| F2 NULL memcpy on OOM | DOWNGRADED | 02 | Base already `_exit(1)`s on OOM. Same outcome. |
| F3 WATCH/UNWATCH/OK desync | REFUTED | 02 | `verify_hdr` rejects WATCH/UNWATCH on vchan. A guest sending a body after OK only desyncs its own stream. |
| F4, F5 | DOWNGRADED | 02 | Hygiene; not guest-reachable. |

The daemon is per-qube, so the worst case is self-DoS. Patch is fine. Harness lacks `-Werror`.

### 07-MEDIUM qrexec (claimed MEDIUM; advisory still says "in progress")
| # | Verdict | Place | Evidence |
|---|---|---|---|
| F1 `!name.policy` temp file | DOWNGRADED (LOW) | 02 | Real, but fails closed and needs a `policy.Replace` caller plus a crash. Not attacker-triggerable. |
| F2 `uuid:` loopback | CONFIRMED (LOW) | 02 | Self-only. |
| F3-F5 C defects | CONFIRMED_WITH_CAVEAT (LOW) | 02 | Seen via patch context; per-qube daemon. |

Patch audit: correct (`.` prefix is ignored by the loader and `_get_path` forbids dots, so no collision). It also rewrites `Ask.evaluate` target resolution, which the advisory does not mention; needs upstream review. 122 policy tests pass (re-run).

### 08-MEDIUM u2f (claimed MEDIUM)
| # | Verdict | Place | Evidence |
|---|---|---|---|
| F1 hidraw OOB read | DOWNGRADED | 02 | Attacker is a process in the same qube. Intra-VM. |
| F2 `ctap2-disable` ignored | DOWNGRADED (LOW) | 01 borderline | `elif` confirmed, enforced on the sys-usb side. Opt-in toggle, needs both files. |
| F3 channel wedge | CONFIRMED (LOW) | 02 | Intra-VM. |
| F4 malformed frames | CONFIRMED_WITH_CAVEAT | 02 | Patch context only. |
| F5 usb-proxy name/serial | CONFIRMED (functional) | 02 | sys-usb controls both strings anyway. |

Patch audit: correct, zero-length messages handled. Tests not re-run (no `fido2`).

## WORKAROUNDS.md (version of 23:19)
| Item | Verdict | Reason |
|---|---|---|
| 1a firewall drop-in | BROKEN | systemd has no heredocs; nft receives literal `<<'NFT'` and fails (rc=1 tested). Nothing is installed, yet "Verify Fixed" greps the unit text and reports OK. |
| 1b user-script block | UNSAFE as written | Drops all forwarded IPv6 unconditionally; `conntrack -F` on every start. |
| 1 self-checks | WRONG | F2 looks for `check=True`, F9 for policy drop in `ip6 qubes forward`. Neither matches the real patch, so both say AFFECTED after patching. |
| 2 qmemman | INEFFECTIVE | The daemon catches the exception and never exits, so `Restart=always` never fires. Self-check greps the wrong module. The "PoC" is not the daemon code path. `maxmem 0` unverified. |
| 3 gui | UNRELATED | `gui-allow-utf8-titles` touches none of the findings. |
| 4 GPG | WEAKENS SECURITY | Shipped `qubes.Gpg2.policy` has no rules (deny); the workaround opens it to every qube via a prompt. `30-user-gpg.policy` sorts before `30-user.policy` and overrides existing denies. Mitigates none of the findings. |
| 5 U2F | INEFFECTIVE | Covers only `u2f.Register`, drops `user=root`, overrides tighter rules, ignores `qubes-ctap-proxy`. |
| 7 qrexec | OK | Audit advice only. |
| 8 Whonix | WRONG self-check | Reads column 7 of `qvm-ls --raw-data`; the 4.3 client (repo tag v4.3.29, not checked on live dom0) prints 6, so it always says OK. `grep @dispvm` flags the patched policy as AFFECTED. The earlier, correct W2/W3/W5 steps were dropped. |

Also: section titles label MEDIUM advisories HIGH, link texts name files that do not exist, and "tested live on 4.3.2" is not evidenced for these commands. The first "zero-risk" version was closer to correct.

## Required actions
1. Keep in 01: 04-F1, 04-F2, 03-F1, 01-F1 (as MEDIUM). Optional: 05-F1, 08-F2. Move the rest to 02 or 03.
2. Rework the firewall F2 fix and the split-gpg2 drain call before publishing.
3. Withdraw WORKAROUNDS items 1a, 2, 4, 5 and fix the self-checks.
4. Drop 06-F1 and 06-F3 as security claims.
5. Rename 01 and 02 to MEDIUM; fix the "LIVE REPRODUCED" label on 01-F1.

Limits: findings marked CAVEAT or UNVERIFIED were not reproduced. Tracker content changed during the audit. Only possible side effect on the lab host: pytest temp files under /tmp.
