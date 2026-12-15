# Context for council round 2 (EXP-U36-01-FABLE): the patch, its commit message, the issue and the PR text

Round 1 judged PLAN.md (option A chosen by all three critics; every point answered in round-1/RESPONSES.md). This round judges the result: the diff and commit message that would ship, and the two texts exactly as they would be posted (placeholders `PROOF_URL` and `ISSUE_NUMBER` are filled at posting time, see the end).

Who wrote what: the patch, its test and the commit message by Claude Fable 5.2 (unchanged since round 1 apart from a clean rebase onto `main` fb2b66d8, `git range-diff` equal). The issue and PR texts by Claude Opus 5.5: the writer gate moved this lane to Opus 5.5 at 10:19Z on 15 Dec because Fable 5.2 access is constrained. No Gemini model wrote anything here.

## Code facts (QubesOS/qubes-core-admin `main` fb2b66d8; add-ons at their `main`)

- `qubes/__init__.py:230-281` `property.__set__`: fires `property-pre-set:<name>`, writes the value, then fires `property-set:<name>`.
- `qubes/events.py`: a post event runs handlers class by class in reversed MRO order (base classes first); extension handlers are registered on `qubes.vm.LocalVM` (`qubes/ext/__init__.py:90-100`), so they run before `AppVM` and `DispVM` handlers. A pre event runs the most derived class first.
- `qubes/vm/appvm.py:61-76` `template_changed()`: on main the only place that sets `active_template` to the old template, called from the `property-set:template` handlers of `AppVM` and `DispVM`. The default of `active_template` is `lambda self: self.template`, so before that call it already returns the new template.
- `qubeswhonix/__init__.py:277-287`, `qubeskicksecure/__init__.py:68-77`: both add-ons handle `property-set:template` and `property-reset:active_template` and retag through `features.check_with_template()`, which follows `active_template` (`qubes/features.py:193-200`). They don't handle `property-set:active_template`.
- In-repo pattern for recording a deferred value in a pre-set handler: `NetVMMixin.on_property_pre_set_netvm` (`qubes/vm/mix/net.py:596-618`) records `deferred-netvm-original`.
- `release4.3` refuses a template change of a running qube (`AppVM.on_property_pre_set_template` raises `QubesVMNotHaltedError`), so 4.3 is not affected.
- Other `property-pre-set:template` handlers on fb2b66d8: `DispVM` (refuses running `auto_cleanup` disposables, runs before the new call), `DVMTemplateMixin.__on_pre_property_set_template` (returns in every branch). None in the add-ons or the other audited repositories.

## Live test (Qubes OS 4.4.1 development in a KVM virtual machine, dom0 boot_id 6017e654; host KSM on, dom0 KSM off; functional test only)

Packages: `qubes-core-dom0-4.4.1-1.96.fc41` as installed, `qubes-core-admin-addon-whonix-4.4.0-1.4`, `qubes-core-admin-addon-kicksecure-4.3.2-1.6`, Xen 4.22.0, Whonix 18 templates. The installed `appvm.py`, `qubeswhonix/__init__.py` and `qubeskicksecure/__init__.py` have the same sha256 as the files on upstream `main`. Repositories: `current` enabled, `current-testing` and `security-testing` disabled. Arms: stock package, then `qubes-core-dom0` built with the repository's spec from `main` fb2b66d8 plus the fix (patched), then from `main` fb2b66d8 alone (reverted). Scripts and full logs: `lab/run2/`, `lab/aws4/out-run2/` in this lane folder (all copied into the proof folder).

| | stock | patched | reverted |
|---|---|---|---|
| running `anon-whonix` (still Whonix: `qubesdb-read /qubes-base-template` = `whonix-workstation-18`) after `qvm-prefs anon-whonix template fedora-44-xfce`: tags | `anon-vm`, `sdwdate-gui-client` removed | kept | removed |
| same, `qrexec-client-vm @default qubes.GetDate` from inside | `Request refused` before, `2026-12-15T09:58:18+00:00` after | refused | answered |
| same, policy evaluated with qrexec's own parser for `personal` `qubes.OpenURL` / `qubes.OpenInVM` | deny before (80-whonix.policy:38,43), ask after | deny | ask |
| running Fedora qube `work` (still Fedora) after `qvm-prefs work template whonix-workstation-18`: `qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck` | `Request refused` before, `y` after | refused | `y` |
| running `work` changed to a Debian template with feature `kicksecure`: tag `sdwdate-gui-client`, ConnectCheck | added, `y` | not added, refused | added, `y` |

The reverted log equals the stock log line for line after normalizing timestamps and disposable names (`lab/compare-arms.sh`); only the header lines (arm name, package release) differ.

Must keep working, all checked in the patched arm: halted qube changes apply at once (A5, B5); running change keeps the old tags, and after shutdown the new template, tags and `gui-events-max-delay` apply and the qube boots the new template (A4, B4); change and change back while running leaves `active_template` default and, unlike stock, no `gui-events-max-delay=100` behind (B3); a second change while running keeps the first template active (C2b); a value that is not a template is refused with nothing deferred (B1b); named disposable like an app qube (D); unnamed disposable still refuses (E); disposable template with a running named disposable accepted and deferred, the disposable boots the new template after restart (G); `qubesd` restart with a change pending keeps `active_template` (F); no tracebacks in the qubesd journal (Z). Admin API clients receive `property-set:active_template` before `property-set:template` on stock and patched alike; with the fix its `oldvalue` is the old template instead of the new one.

One note: in the patched arm's G3 the first `qvm-shutdown --wait` of the named disposable took 81 s (journal: "Begin shutting down" at 10:12:18 and again at 10:13:18, halted at 10:13:39) and qvm-shutdown retried once. That disposable's own template did not change, and for the halted disposable template the new handler returns at once. Section G repeated alone with the fix installed: shutdowns took 12 s and 8 s, no retry (`arm-2g-repeat.sh.log`).

## Unit tests and CI (Fedora 41 container, Python 3.13.9, pytest 8.3.4)

`./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py`: main fb2b66d8 42 passed; main with only the test change 2 failed (TC_90_AppVM.test_003_template_change_running, TC_00_DispVM.test_007_template_change: the extension-style handler saw the new template), 40 passed; the fix 42 passed; the fix with `qubes/vm/appvm.py` and `qubes/vm/dispvm.py` from main 2 failed, 40 passed. Full suite on main and on the fix: 14 failed, 1073 passed, 125 skipped, 3 xfailed, 36 errors on both, the same 50 storage pool tests (no loop devices in the container). black, pylint 10.00/10 and mypy clean on both.

## The tag: [sec:low] or [bug:low]

Round 1: GPT 6.3 Astra and Gemini 4 Neon accepted `[sec:low]` on condition that the live run shows the same guest gaining access; Claude Opus 5.5 argued `[bug:low]`. Evidence for both sides:

- For sec (D4.1, four grounds): attacker = code in a compromised qube that is running, controlling its own qrexec calls; boundary = dom0's qrexec policy decision, which the Whonix policy uses on purpose ("Harden against potential IP leaks by not allowing a compromised Whonix-Workstation to open files, URLs, or applications in VMs other than Whonix-Workstation VMs", `80-whonix.policy:32-34`; `qubes.GetDate * @tag:anon-vm @anyvm deny`, `90-default.policy:34`); precondition = an administrator changes the template of a running qube between a Whonix or Kicksecure template and another one, possible only on 4.4 development; shown = in the same running guest, refused calls are answered, and the fix stops it. The deferral is the design: QubesOS/qubes-core-admin#870 ("you may change it live, but it only applies on the next boot") and the add-on PRs QubesOS/qubes-core-admin-addon-whonix#31 / kicksecure#3 ("the active_template should be preferred in favor of the template property"). D4.1a: rarity, community-template status and development-only status lower the priority, not the kind.
- For bug: the administrator chose the new template, so the qube gets these permissions at its next start anyway; OpenURL/OpenInVM become ask, not allow; maintainers labelled earlier wrong-Whonix-tag reports (QubesOS/qubes-issues#7276, #10645) as plain bugs with `community template`. Neither of those involved a running guest getting the policy of a system it doesn't run.
- The texts state both limits plainly (same permissions at the next start; a prompt isn't access) and that no Tor bypass, address leak or code execution was shown.

## Posting mechanics (for the reviewer's information)

The issue is filed first (the commit's last line names it). Then `finalize-pr.sh <issue number> <proof permalink>` puts `Fixes QubesOS/qubes-issues#<N>` as the commit's last line without changing the tree (38f107f496626a5c92541174a4bcc3f8f54e8b49), rebuilds the bundle and fills `ISSUE_NUMBER` and `PROOF_URL` in the PR text. `PROOF_URL` in both texts is the tracker permalink of the proof folder, filled when it is published. Qubes-issues template for a `[sec:...]` title: "Bug report (Markdown template)" (the post tool takes the Minor template only for `[bug:low]`).

## What changed since round 1 (from round-1/RESPONSES.md)

Reset on a change back kept in `property-set:template`; docstrings of `template_changed()` and the DispVM pre-set handler updated; the test adds its handler to the existing LocalVM set with a cleanup, compares objects and asserts the refusal branch leaves `active_template` default; commit subject "Set active_template before template changes"; `@ben-grande` mentioned in the issue; no claims about event order changes or merge commits.
