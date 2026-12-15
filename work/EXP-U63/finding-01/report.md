# EXP-U63 finding 01: a template change on a running qube moves the Whonix and Kicksecure tags at once (independent live re-run of EXP-U36-01)

Verdict: **confirmed**, and it holds in the three directions tested. Tier: live, nested Qubes OS R4.4 development lab (KSM on at L0, dom0 KSM off), plus source reading. It matches EXP-U36-01 and narrows two of its details (below). Proposed tag: `[sec:low]` (EXP-U36: sec:low; GPT 6.3 Astra's verification read: sec:mid; Gemini 4 Neon's read: sec:low). The priority judge decides.

## Security grounds

- Attacker and what they control: untrusted code in a running qube, making its own qrexec calls.
- Boundary: the dom0 qrexec policy. The rules keyed on the tags `anon-vm` and `sdwdate-gui-client` (`90-default.policy:34`, `80-whonix.policy:6-48`) keep Whonix qubes from getting the clearnet-synced system time (dom0 passes `qubes.GetDate` on to the clock qube, `sys-net` in this lab, while it runs) and from opening URLs, files or apps in non-Whonix qubes, and limit the `sys-whonix` sdwdate-gui services to Whonix and Kicksecure clients.
- Precondition: R4.4 (deferred template changes, qubes-issues#8070). An administrator, or a management qube allowed to set `template`, changes the template of the running qube between a Whonix or Kicksecure template and another one. This is an explicit action, not default behavior. R4.3 refuses a template change on a running qube (`release4.3` `qubes/vm/appvm.py:131-139`, source reading only).
- Shown: while the change is pending, the qube's own calls are decided by the tags of the template it is not running. A running Whonix Workstation qube got the clock qube's time through `qubes.GetDate` (refused before; `clockvm` is `sys-net`, log `91`), and its `qubes.OpenURL` to `personal` reached the confirmation prompt instead of a refusal. A running Fedora qube reached `sdwdate-gui.ConnectCheck` and `sdwdate-gui.Connect` in `sys-whonix` (refused before). Not shown: a Tor bypass, an IP address leak, code execution, or a user accepting a prompt.

## Environment

aws4 L0 (`boot_id f5499e3c-8777-430a-b19c-e05bdad32330`, KSM on, QEMU `mem-merge=on`), dom0 `boot_id 9415e87f-9a52-4518-b844-4b8bfd292d53`, Qubes release 4.4.1 (Rdevel), Xen 4.22.0, kernel 6.18.66-2.qubes.33.fc41. Updated from `rdevel` current-testing on 15 Dec: `qubes-core-dom0` 4.4.1-1.99 (changelog `fb2b66d8`), `qubes-core-admin-addon-whonix` 4.4.0-1.4, `qubes-core-admin-addon-kicksecure` 4.3.2-1.6. The installed `appvm.py`, `dispvm.py`, `qubesvm.py`, `__init__.py`, `events.py`, `features.py`, `ext/vm_config.py`, `api/internal.py`, `api/misc.py`, `app.py` and both add-on `__init__.py` files have the same SHA-256 as the files at qubes-core-admin `fb2b66d8a11b`, addon-whonix `cc2b3689`, addon-kicksecure `a889f199` (logs `00`, `01`, `02` and the hash list in NOTES.md).

## Mechanism (source, fb2b66d8)

1. `qubes.property.__set__` stores the new value (`qubes/__init__.py:267`) before it fires `property-set:template` (lines 270-281).
2. Extension handlers default to `qubes.vm.LocalVM` (`qubes/ext/__init__.py:98`) and are added to its `__handlers__` (line 49).
3. Post-events run the class groups in reversed MRO order (`qubes/events.py:172-176`), so the `LocalVM` group, with the Whonix and Kicksecure `on_property_set_template` handlers (`qubeswhonix/__init__.py:277-287`, `qubeskicksecure/__init__.py:68-78`), runs before `AppVM.on_property_set_template` (`qubes/vm/appvm.py:204-209`).
4. On the first change of a running qube, `template_changed()` pins `active_template = oldvalue` (`appvm.py:61-76`). Until then `active_template` falls back to `template`, which already holds the new value, and `check_with_template()` reads `active_template` (`qubes/features.py:193-200`). So the add-ons see the new template.
5. Neither add-on handles `property-set:active_template`. Both handle `property-reset:active_template`, which fires when the deferred template is applied at shutdown, and when the template is set back while the qube runs.
6. `DispVM.on_property_set_template` (`dispvm.py:941-958`) calls the same `template_changed()` for named disposables, so they take the same order in the code. Not tested.

## Live results (this lane's scripts, written from the reports)

| Case | Before the change | While the change is pending | Log |
|---|---|---|---|
| A: `anon-whonix`, whonix-workstation-18 -> fedora-44-xfce | tags `anon-vm`, `sdwdate-gui-client`; `qubes.GetDate` "Request refused" (rc 126); `qubes.OpenURL`/`qubes.OpenInVM` to `personal` refused | tags gone, `active_template` still whonix-workstation-18, xid 8, `/etc/whonix_version` 18, root `vm-whonix-workstation-18-root`; `qubes.GetDate` answered `2026-12-15T04:51:43+00:00`; policy for OpenURL, OpenInVM, StartApp to `personal`: deny -> ask; live OpenURL showed the dom0 prompt (screenshot `f01-A3-ask-prompt.png`); the qube's own `sdwdate-gui.ConnectCheck` denied about once a second, with dom0 notifications | `10`, `11` |
| A after shutdown | | `active_template` reset, root `vm-fedora-44-xfce-root`, boots Fedora 44; tags absent, which now matches | `11` |
| B: `work`, fedora-44-xfce -> whonix-workstation-18 | no Whonix tags; `sdwdate-gui.ConnectCheck`/`.Connect`/`whonix.NewStatus` to `sys-whonix` refused | both tags and `gui-events-max-delay=100` added, guest still Fedora (xid 10, root `vm-fedora-44-xfce-root`); `ConnectCheck` answered `y` by the gateway script; `Connect` rc 0; `NewStatus` allowed but rc 127 (no such service on whonix-gateway-18, log `05`); `qubes.GetDate` now refused | `12` |
| B, changed back while running | | tags removed; `gui-events-max-delay=100` stays after shutdown | `12` |
| K: Kicksecure add-on, Debian clone marked `kicksecure=1` | Fedora qube: `ConnectCheck` refused | `sdwdate-gui-client` added at once while still Fedora; `ConnectCheck` answered `y` | `13` |
| K reverse: running marked qube -> Fedora | `ConnectCheck` answered `y` | tag removed at once while still running the marked system; `ConnectCheck` refused | `13` |

The issue's steps 1-8, run exactly as written, are in logs `80`, `82`, `83`.

## Fix test (three arms, test-only change, not a submission)

PATCH-SPEC option B as a test-only guard in both installed add-ons (`if event == "property-set:template" and not vm.is_halted(): return`, diff in log `20`), qubesd restarted. Log `21` = unmodified packages, `23` = guard, `25` = after restoring the original files (`rpm -V` clean, log `22`).

| Check (log line `RESULT`) | Unmodified | Guard | Restored |
|---|---|---|---|
| T1 `anon-whonix` tags while the change is pending | [] | [anon-vm, sdwdate-gui-client] | [] |
| T1 `qubes.GetDate` from `anon-whonix` | answered | refused | answered |
| T1 policy `qubes.OpenURL` `anon-whonix` -> `personal` | ask | deny | ask |
| T2 `work` tags while the change is pending | [anon-vm, sdwdate-gui-client] | [] | [anon-vm, sdwdate-gui-client] |
| T2 `gui-events-max-delay` while pending / after changing back | 100 / 100 | None / None | 100 / 100 |
| T2 `sdwdate-gui.ConnectCheck` `work` -> `sys-whonix` | answered | refused | answered |
| T4 `ksapp` tag while the change is pending | [sdwdate-gui-client] | [] | [sdwdate-gui-client] |
| Must keep working: T3 tags after shutdown applies Whonix; T4 tag after shutdown; T5 halted changes; T6 new Whonix qube; T7 tags after a qubesd restart | as expected | same | same |

Not covered by the arms: the live OpenURL prompt, the OpenInVM and StartApp policies, `sdwdate-gui.Connect`, the reverse Kicksecure direction, tag removal at shutdown after a pending Whonix-to-Fedora change, and a qubesd restart while a change is pending. Owner of the fix: undecided. The guard repeats one lifecycle check in two repositories, while a core fix (pinning `active_template` before extensions see `property-set:template`) would cover every extension. The issue asks the maintainer. PATCH-SPEC addendum in `patch/PATCH-SPEC-addendum.md`.

## Differences from EXP-U36 and EXP-U36-ver

- Matches: the tag flip in both directions, `qubes.GetDate` refused -> answered, OpenURL/OpenInVM to `personal` deny -> ask, the leftover `gui-events-max-delay`, the handler order.
- Narrows: on Whonix 18, `/etc/os-release` reads `ID=debian`, not `ID=whonix`; this lane identified the system by `/etc/whonix_version` and `anon-ws-base-files`. `whonix.NewStatus` is allowed by the new policy but has no service on whonix-gateway-18 (rc 127), so only the two `sdwdate-gui` services are reachable.
- Adds: the qube's own `sdwdate-gui` breaks during the window (one dom0 denial notification per second); a live OpenURL prompt on a full-screen screenshot; the Kicksecure add-on in both directions; three fix arms.
- Model independence: the live re-run is by Claude Opus 5.5 (Anthropic, the same family as Fable 5.2, which found 01). The third-family read is by GPT 6.3 Astra (`COUNCIL/EXP-U63-VERIFY-F01F02/round-1/openai_gpt-6.3-astra.md`): every claim supported with narrowings, none refuted.
