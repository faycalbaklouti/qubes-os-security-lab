# finding-04: qubes.GetDate provides a silent zero-dialog existence oracle across AI roles and hidden projects

- Target: `alex-schose/qubes-mcp` v1.2.0 (`9bf3b7df5118df678fe6c02333120580f17542f5`) on Qubes OS 4.3.2
- Component: `policy/30-mcp-control.policy` (interaction of A0/A3/A4/A7/F with Qubes `90-default.policy`'s `qubes.GetDate * @anyvm @anyvm allow target=dom0`)
- Evidence tier: live bare-metal Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1`, `qubes-core-dom0-4.3.53-1`, Xen 4.19.6, KSM off) + 3-arm policy-parser harness

## What breaks

`CLAUDE.md` states that an AI lead or worker can only probe whether a guessed name is another project's lead, a guarded qube, the hub, a hidden project's qube, or a blocked/held qube *"at the cost of a dialog when it is not"* (via `qubes.Filecopy`, `qubes.OpenURL`, or `qubes.OpenInVM`, where every miss raises a blocking confirmation dialog in dom0).

In reality, Qubes' `90-default.policy` allows `qubes.GetDate * @anyvm @anyvm allow target=dom0` for any non-`@tag:anon-vm` qube, and `policy/30-mcp-control.policy` has no `qubes.GetDate` rule for `@tag:ai-managed` ahead of the catch-all target denies in A0 (`@tag:qmcp-blocked`, `@tag:qmcp-quarantine`), A3 (`mcp-control`), A4 (`@tag:qmcp-lead`), A7 (`@tag:qmcp-guarded`), and F (`@tag:qmcp-hubblind`).

When any non-Whonix AI qube runs `qrexec-client-vm <candidate> qubes.GetDate`:

- Every **miss** (a nonexistent name, rewritten to `@default`, or any normal non-AI qube) falls through to `90-default.policy` and **succeeds immediately (`rc=0`) with zero dialogs, zero desktop notifications, and zero qmcp audit log entries**.
- Every **hit** on the hub (even under a custom `--hub` name), another project's lead (`ai-<label>-lead`, where project labels are 1–8 lowercase chars), any guarded qube (template, gateway, or model qube), any hidden project's qube, or any blocked/held qube hits A0/A3/A4/A7/F and **fails immediately (`rc=126`)**.

A compromised lead or worker can therefore dictionary-scan short project labels (`ai-dev-lead`, `ai-work-lead`, `ai-sec-lead`, ...), guarded names, or custom hub names without triggering a single blocking operator dialog on misses. (Each *hit* still triggers Qubes' standard "Denied: qubes.GetDate" notification, and hidden anonymous projects use 8-char random labels so they are not dictionary-guessable, though any leaked hidden name can be confirmed with no dialog.)

## Threat model

- Attacker: a compromised lead or worker in AI space (or the hub via any managed worker).
- Configuration: default `qubes-mcp` 1.2.0 installation on Qubes OS 4.3.2 with non-Whonix AI qubes.
- Boundary crossed: cross-project and hidden-project name confidentiality (silent zero-dialog existence oracle across A0/A3/A4/A7/F, contradicting `CLAUDE.md`'s documented dialog cost).

## Fix

Patch: `patch/0001-policy-close-silent-zero-dialog-qubes.GetDate-existe.patch` (based on `9bf3b7d`).

Because `qubes.GetDate` with `target=dom0` always runs in `dom0` and never wakes or touches the named target VM, place:

```
qubes.GetDate              *  @tag:anon-vm     @anyvm                   deny
qubes.GetDate              *  @tag:ai-managed  @anyvm                   allow  target=dom0
```

below A0's source denies (keeping stopped/held sources denied `notify=no`) and below A1 (keeping `@dispvm` denied), and above the target-specific denies (A0 target denies, A3, A4, A7, F). Every named target then returns the same `allow target=dom0` without touching any qube, while `@tag:anon-vm` keeps its deny.

## Three-arm proof (live bare-metal Qubes OS 4.3.2, KSM off)

Executed from running `ai-alpha-lead` via real `qrexec-client-vm <target> qubes.GetDate`. Full raw logs: `live-proof/04-arm1-before.txt`, `live-proof/05-arm2-after-and-regression.txt`, `live-proof/06-arm3-reverted.txt`, and `poc/harness-{before,after,reverted}.txt`.

| Arm | `missing` | `hub` | `guarded-tpl` | `hidden-lead` | Whonix control (`@default`) |
|---|---|---|---|---|---|
| Before (`9bf3b7d`) | `rc=0` | `rc=126` | `rc=126` | `rc=126` | `rc=126` |
| After (patched) | `rc=0` | `rc=0` | `rc=0` | `rc=0` | `rc=126` |
| Reverted (`9bf3b7d`) | `rc=0` | `rc=126` | `rc=126` | `rc=126` | `rc=126` |

Normal-use regression check after patch: `ai-hub-w1 -> @default qubes.GetDate` returned `rc=0`, `qmcp check: GREEN` (all 62 precedence claims passed), and `tests/test_policy.py` passed (including rule-necessity checks).
