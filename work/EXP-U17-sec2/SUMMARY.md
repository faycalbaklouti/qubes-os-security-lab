# EXP-U17 Second Adversarial Review (EXP-U17-sec2)

## Reviewer Model, Fallback Status, and Completeness

This review was dispatched to `anthropic/claude-fable-5-2`, which declined the initial attempt under the provider's usage policy. The entire review ran on the fallback model `google/gemini-4-neon` (thinking xhigh).

The first verifier run (`EXP-U17-ver/SUMMARY.md`) also fell back from `anthropic/claude-fable-5-2` to `google/gemini-4-neon` (thinking xhigh), so both passes ran on the same model and model family. Under `/home/user/AGENTS.md` sections 2-3 and this task's contract, all three items count as an incomplete second review and do not yet satisfy the two-model-family bar required before claiming security impact in public. A direct non-refusing review from another model family (for example `anthropic/claude-opus-5-5` or `gpt-astra`) is still required before publishing any security claim.

No GitHub posts, judge-queue edits, subagent spawns, or throwaway nested lab boots were performed. Every proof log from `EXP-U17-ver` was inspected directly, and all three code paths were re-derived against upstream `origin/main` on `aws` (`<lab-host>`, `boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`) and shipped R4.3.2 packages on `perf3bm` (`boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9`, read-only).

## Summary Table

| Item | Component | Technical Verdict | Second-Review Status | Patch Readiness | Actual Model |
|---|---|---|---|---|---|
| `EXP-U17-01` | `QubesOS/qubes-mgmt-salt` (`qubessalt/__init__.py`) | confirmed (`[sec:mid]`) | Incomplete (Fable declined; fallback `google/gemini-4-neon`, same model as `EXP-U17-ver`) | Needs revision (retry `except` bug on R4.3.2 and R4.4 `main`; cleanup window before `try:`) | `google/gemini-4-neon` (fallback from `anthropic/claude-fable-5-2`) |
| `EXP-U17-02` | `QubesOS/qubes-core-qrexec` (`qrexec/policy/parser.py` `ValidateParser`) | downgraded to bug with no security impact (defense-in-depth hardening) | Incomplete (Fable declined; fallback `google/gemini-4-neon`, same model as `EXP-U17-ver`) | Needs revision (breaks local `dom0` `qubes-global-config` / `qubes-policy-editor-gui` when existing files use `!include-dir` or external `!include`) | `google/gemini-4-neon` (fallback from `anthropic/claude-fable-5-2`) |
| `EXP-U17-03` | `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` (`qvm/sys-gui-gpu.sls`) | confirmed (`[sec:low]`) | Incomplete (Fable declined; fallback `google/gemini-4-neon`, same model as `EXP-U17-ver`) | Ready (minimal 2-line idiomatic fix, no regressions) | `google/gemini-4-neon` (fallback from `anthropic/claude-fable-5-2`) |

## Item 1: EXP-U17-01 (`QubesOS/qubes-mgmt-salt`, `qubessalt/__init__.py`)

### Verdict and Model Attribution

Technical verdict: confirmed (`[sec:mid]`), with two concrete patch defects to fix before opening a PR. Second-review status: incomplete second review because `anthropic/claude-fable-5-2` declined the attempt under usage policy and this review executed on fallback `google/gemini-4-neon` (thinking xhigh), which is the same model that produced `EXP-U17-ver`.

### Reason

`ManageVM.salt_call()` unconditionally reuses any existing domain named `('disp-mgmt-' + self.vm.name)[:31]` without checking class, template, or network isolation. Git history shows this lookup is a 2016 pre-DispVM leftover (`0e356931`, retained during the 2017 core3 migration `9e59de52`), not intended design. Under the Qubes threat model for `qvm-backup-restore --paranoid-mode`, the backup archive and `@tag:backup-restore-mgmt` disposable are untrusted, yet `85-admin-backup-restore.policy` allows creating a hidden `internal=1` `AppVM` named `disp-mgmt-<target>` with a malicious `/rw/usrlocal/etc/qubes-rpc/qubes.SaltLinuxVM` handler. When `qubesctl` later manages `<target>`, `dom0` grants that restored `AppVM` `qubes.VMRootShell` (`user=root`) into `<target>` and copies `<target>`'s rendered Salt pillars to it, achieving cross-qube root execution in an opt-in but real Qubes workflow (default `qubes-vm-update` does not use `qubesctl`, which keeps severity at `sec:mid`).

### Evidence Checked

Upstream `QubesOS/qubes-mgmt-salt` `origin/main` `f3619c8a669cc76961f551fae64ed618b0d6e4bb` (`qubessalt/__init__.py`, `qubesctl`, `qubes.SaltLinuxVM`, and `git log -p -L 145,165:qubessalt/__init__.py`: `0e356931`, `9e59de52`, `d8a27874`), cross-repo `disp-mgmt` search, GitHub PRs and issues (`#10243`, `#10505`, `#11358`), and tracker `DOM0-REM-02` records.

Shipped R4.3.2 on `perf3bm`: `qubes-mgmt-salt-4.2.4-1.fc41.noarch`, `qubes-mgmt-salt-admin-tools-4.2.4-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, `/etc/qubes/policy.d/85-admin-backup-restore.policy`, and `/usr/lib/python3.13/site-packages/qubessalt/__init__.py:133-239`.

Proof logs in `EXP-U17-ver/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/` (`before-stock-4.2.4-1.txt`, `after-patched-4.2.4-2.u17.txt`, `regression-parallel-shared-prefix.txt`, `unit-tests.txt`). The live R4.3.2 before/after logs prove the paranoid-restore root hijack (`/tmp/u17_01_root_proof` written as `uid=0(root)` in `e2e-u17-victim`) and post-fix isolation (`disp-mgmt-e2e-u17-vict-22b7dc28`, `CONFIRMED_NO_HIJACK`) plus parallel shared-prefix separation (`RC=0`, zero leftovers). One minor log discrepancy: Step 6 in `before-stock-4.2.4-1.txt` mentions captured victim Salt pillars in its heading but prints only `qvm-ls` proving `AppVM` persistence; pillar copying into `dispvm` is still guaranteed by `qubessalt/__init__.py:180-185`.

Live read-only `qubesadmin` exception probe on `perf3bm`, plus upstream `qubes-core-admin` `origin/main` `d6f47cb426bf` (`qubes/api/admin.py:1715-1718`, `qubes/exc.py:78`) and `qubes-core-admin-client` `origin/main` `9bd168a0688e` (`qubesadmin/base.py:131-141`, `qubesadmin/exc.py`).

### Maintainer Patch Review (`9748b2fd`, needs revision)

Always creating a fresh `DispVM` via `add_new_vm('DispVM', ...)` with a unique `disp-mgmt-*` name is the right general design (`admin.vm.CreateDisposable` / `DispVM.from_appvm` can return a preloaded disposable that already booted with networking and GUI enabled, which does not fit `netvm=None`, `gui=False` management disposables).

However, the retry loop has two concrete defects. First, live probing on `perf3bm` (R4.3.2) showed `add_new_vm('DispVM', ...)` raises `qubesadmin.exc.QubesValueError` for both an existing name (`VM dom0 already exists`) and a misconfigured management template (`template for disposable (fedora-44-xfce) needs to be an AppVM with template_for_dispvms=True`). Catching `QubesValueError` unconditionally retries 10 times and hides real template misconfiguration behind `"Failed to allocate unique management DispVM name for ..."`. Worse, on `qubes-core-admin` `origin/main` (`qubes/api/admin.py:1716`), duplicate names raise `QubesVMAlreadyExistsError(QubesException)`, which `qubesadmin` maps to plain `QubesException` (not `QubesValueError`), so the retry loop will not catch collisions on R4.4. Catch `(qubesadmin.exc.QubesValueError, qubesadmin.exc.QubesException)`, call `self.app.domains.clear_cache()`, and `continue` only if `name in self.app.domains` (otherwise `raise`).

Second, setting `dispvm.features['internal']`, `dispvm.features['gui']`, `dispvm.netvm`, and `dispvm.auto_cleanup` sits before `try:`, so a failure or exit signal between `add_new_vm()` and `try:` leaks an unstarted `DispVM`. Move those four lines inside `try:`. Catching `KeyError` around `del self.app.domains[dispvm.name]` is fine because `QubesVMNotFoundError` inherits from `KeyError` (verified on `perf3bm`).

## Item 2: EXP-U17-02 (`QubesOS/qubes-core-qrexec`, `ValidateParser`)

### Verdict and Model Attribution

Technical verdict: downgraded to bug with no security impact under default or common Qubes configurations (defense-in-depth hardening only). Second-review status: incomplete second review because `anthropic/claude-fable-5-2` declined the attempt under usage policy and this review executed on fallback `google/gemini-4-neon` (thinking xhigh), the same model that produced `EXP-U17-ver`.

### Reason

No default or common Qubes OS configuration exposes this boundary. Neither default R4.3.2 nor `sys-gui`, `sys-gui-gpu`, or `sys-gui-vnc` delegates `policy.Replace` or `policy.include.Replace` to any qube, and the only shipped delegation (`include/admin-policy-rwx` in `90-admin-policy-default.policy`) explicitly warns that policy-write services grant full control over the system (even a single-file `policy.Replace +30-e2e-u17-dir`, Test 2d, already allows writing `qubes.VMShell * attacker dom0 allow user=root`). A trust-boundary crossing exists only under a custom, undocumented manual policy granting an untrusted qube `policy.include.Replace +<name>` on a `!include-service`-only file without `policy.Replace`, where `qubes-policy-admin` (running as `dom0` `user`, group `qubes`, not `root`) leaks file existence and the third whitespace token of `user:qubes`-readable files whose first non-comment line has 3 or more tokens. Because no default or common Qubes configuration creates that boundary, this does not meet the security claim bar and should be treated as non-security defense-in-depth hardening.

### Evidence Checked

Upstream `QubesOS/qubes-core-qrexec` `origin/main` `af105736920a03d5ad1baa4c0406c67578404d20` (`qrexec/policy/parser.py`, `qrexec/policy/parser_compat.py`, `qrexec/policy/admin.py`, `qrexec/policy/admin_client.py`, `qrexec/tools/qubes_policy_admin.py`, `policy.d/90-admin-policy-default.policy`, `doc/multifile-policy.markdown`, `qrexec/tests/policy/admin.py`).

Cross-repo search across `qubes-mgmt-salt-dom0-virtual-machines` (`qvm/template-gui.jinja`), `qubes-desktop-linux-manager` (`qubes_config/policy_editor/policy_editor.py`, `qubes_config/global_config/policy_manager.py`), and `qubes-doc`; GitHub PRs and issues (`#9912`, `#10746`).

Shipped R4.3.2 on `perf3bm`: `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, `/etc/qubes/policy.d/*`, `/etc/qubes-rpc/policy.*`, and installed `parser.py:2126-2180`.

Proof logs in `EXP-U17-ver/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/` (`before-stock-4.3.15-1.txt`, `after-patched-4.3.15-1.txt`, `unit-pytest-215.txt`). The logs accurately show the `user:qubes` token oracle on a crafted 3-token file (`/home/user/u17_dom0_secret.txt`) and `/etc/fstab` line 12, and confirm `/var/lib/qubes/qubes.xml` returned only `wrong number of fields` with zero content leaked. Test 2d (`policy.Replace +30-e2e-u17-dir`) crosses no trust boundary because the caller already controls a top-level `.policy` file.

### Maintainer Patch Review (`aa6f9c8d`, needs revision)

`doc/multifile-policy.markdown` explicitly supports `!include` and `!include-dir` with arbitrary paths and symlinks, and `PolicyAdmin.policy_get_files()` (`admin.py:296-300`) explicitly handles rules loaded from outside `self.policy_path`. Because `qubes-global-config` and `qubes-policy-editor-gui` in `dom0` call `PolicyClient` -> `PolicyAdmin` -> `ValidateParser`, and `ValidateParser` parses all existing files in `/etc/qubes/policy.d/` on every save, rejecting any out-of-bounds `!include` or any `!include-dir` other than `policy_path/include` breaks `qubes-global-config` and `qubes-policy-editor-gui` for any `dom0` administrator who uses `!include-dir custom.d`, an external `!include`, or a symlinked policy file, even when editing an unrelated file such as `50-config-usb.policy`.

Allowing `is_dir` only when `path == include_path` (`/etc/qubes/policy.d/include`) is also misaligned with Qubes policy layout because `include/` normally contains extensionless `!include-service` files ignored by `filter_filepaths()`, whereas a real drop-in subdirectory such as `/etc/qubes/policy.d/custom.d` gets rejected. (`!compat-4.0` is unaffected because `Compat40Loader` uses its own `resolve_path` and `resolve_filepath`, not `ValidateParser`.) If pursued as hardening, enforce path bounds only on directives inside `self.overrides` (newly submitted content) rather than pre-existing local admin files.

## Item 3: EXP-U17-03 (`QubesOS/qubes-mgmt-salt-dom0-virtual-machines`, `qvm/sys-gui-gpu.sls`)

### Verdict and Model Attribution

Technical verdict: confirmed (`[sec:low]`), with a minimal, ready-to-submit 2-line fix. Second-review status: incomplete second review because `anthropic/claude-fable-5-2` declined the attempt under usage policy and this review executed on fallback `google/gemini-4-neon` (thinking xhigh), the same model that produced `EXP-U17-ver`.

### Reason

In `qvm/sys-gui-gpu.sls`, the `allow` branches set `target=sys-gui-gpu`, while the `ask` branches (`mouse-action: ask` is the default; `keyboard-action: ask` is opt-in) set only `default_target=sys-gui-gpu`. Git history (`dc193ab` and `5999317` for `#9980`) confirms this was an accidental omission rather than intended design, since every surrounding rule redirects USB and PS/2 input away from `dom0` to `sys-gui-gpu`. Because `Ask.evaluate()` calls `collect_targets_for_ask()` whenever `target=` is unset, `dom0` remains in `targets_for_ask = ['sys-gui-gpu', 'dom0']`. In a `sys-gui-gpu` setup, `sys-gui-gpu` does not have code execution in `dom0` (even with default `admin-global-permissions: 'rwx'`, `admin-global-rwx` grants only Admin API VM, pool, and property calls), yet it serves as `sys-usb`'s `guivm` answering `policy.Ask`. Replying `allow:dom0` launches `/etc/qubes-rpc/qubes.InputMouse` (`input-proxy-receiver --mouse`) or `qubes.InputKeyboard` (`input-proxy-receiver --keyboard --mouse`) as `root` in `dom0`, exposing `dom0` root userspace and `/dev/uinput` to `sys-usb` across the GUI-domain boundary.

### Evidence Checked

Upstream `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` `origin/main` `e0836d5424d984fa4e3ba69509889efd44bb7dfe` and `origin/release4.3` `823040c351e11457354cc77341d99be059f5213c` (`qvm/sys-gui-gpu.sls`, `pillar/qvm/sys-gui-gpu.sls`, `qvm/sys-gui-gpu-vm.sls`, `qvm/template-gui.jinja`, `qvm/sys-usb.sls`, `qvm/sys-gui.sls`, `qvm/sys-gui-vnc.sls`, and `git log -p` including `dc193ab` and `5999317`).

Upstream `QubesOS/qubes-core-qrexec` `origin/main` `af105736920a` (`Ask.evaluate()` in `parser.py:1240-1343`, `doc/qrexec-policy.rst:60-92`, `tests/policy/parser.py:1982-2002`, commit `4d62b9e`, `qrexec_policy_exec.py:64-106`, `qrexec_policy_agent.py:550-615`), plus GitHub issue `#9980` and open PRs on `qubes-mgmt-salt-dom0-virtual-machines`.

Shipped R4.3.2 on `perf3bm`: `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch`, `/srv/formulas/base/virtual-machines-formula/qvm/sys-gui-gpu.sls`, `/etc/qubes/policy.d/90-admin-default.policy`, and `/etc/qubes-rpc/qubes.Input{Mouse,Keyboard}`.

Proof logs in `EXP-U17-ver/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__sys-gui-gpu-ask-target/` (`before-stock-4.3.19-1.txt`, `after-patched-4.3.19-2.u17.txt`). Real Salt rendering, `qubes-policy-lint`, `FilePolicy` (`targets_for_ask` and `handle_user_response`), and `qrexec-policy-exec --assume-yes-for-ask --just-evaluate` cleanly prove the before/after policy evaluation and `allow`/`deny` regression on built RPM `4.3.19-2.u17.fc41`.

### Maintainer Patch Review (`a0751b19`, ready)

The 2-line fix adds `target=sys-gui-gpu` alongside `default_target=sys-gui-gpu` on both `ask` branches (`qvm/sys-gui-gpu.sls:56,64`). Combining `target=sys-gui-gpu` and `default_target=sys-gui-gpu` is explicitly supported and tested in `qubes-core-qrexec` (`parser.py:1289-1335`, `doc/qrexec-policy.rst:78-91`, `test_074_eval_to_default_dom0`, `qrexec_policy_agent.py:591-610`), restricts `targets_for_ask` to `['sys-gui-gpu']` (blocking `dom0` even with `50-config-input.policy` present), keeps `sys-gui-gpu` pre-selected in the prompt, passes `qubes-policy-lint`, and leaves `allow`/`deny` branches and sibling `sys-gui`/`sys-gui-vnc` states untouched.
