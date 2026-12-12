# Opt-in RemoteVM, multi-GuiVM, and custom `@dispvm` qrexec policy bypasses (plus `H02-05` retraction)

| | |
|---|---|
| **Finding IDs** | `H02-01` (**HIGH** in opt-in RemoteVM setups / **MEDIUM** for Part B), `H02-02` (**HIGH** in opt-in multi-GuiVM setups / **MEDIUM** overall), `H02-03` (**MEDIUM**), `H02-04` (**MEDIUM**); **`H02-05` REFUTED** (retracted below) |
| **Severity** | **MEDIUM** overall (**HIGH** inside opt-in RemoteVM or multi-GuiVM deployments) |
| **Upstream issue & PR (`H02-02`)** | [`QubesOS/qubes-issues#11367`](https://github.com/QubesOS/qubes-issues/issues/11367), PGP-signed PR [`QubesOS/qubes-core-qrexec#260`](https://github.com/QubesOS/qubes-core-qrexec/pull/260) (head `2f4115a62182`, [`03-qubes-core-qrexec-guivm-ask-scope.diff`](../../patches/verified/baremetal-and-community-20261211/03-qubes-core-qrexec-guivm-ask-scope.diff)) |
| **Why this is outside the default QSB folder** | All four surviving bugs (`H02-01`..`H02-04`) are confirmed in both installed `qubes-core-qrexec-dom0-4.3.15` (`qubes-core-dom0-4.3.53`) and upstream `qubes-core-qrexec` `origin/HEAD` (`662cbf08f743`). None are reachable on an unmodified default Qubes OS 4.3.2 install: `H02-01` requires opt-in `RemoteVM` setup, `H02-02` requires an opt-in non-dom0 `GuiVM` (`sys-gui*`) while `vault` remains on `dom0`, and `H02-03`/`H02-04` require custom administrator policy rules using `@dispvm:` source tokens or `@dispvm:uuid:`/`@dispvm:<name>`/`@adminvm` deny rules above `ask` rules (default `80-whonix.policy` is not affected). Opposite-family verifier `v02-qrexec-policy` confirmed all four as `CONFIRMED_NON_QSB` and **refuted `H02-05` live**. |
| **How it was proven** | Independent re-derivation with negative controls against the real `qubes-core-qrexec` policy parser (`reproducers/H02-01-to-04-qrexec-policy/test_h02_findings.py`, `7/7 passed`), 936-case invariant fuzzer (`fuzz_policy_invariants.py`, surfacing 163 deny-bypass combinations across 4 root causes), and line-by-line parity verification against live `dom0` `qubes-core-qrexec-dom0-4.3.15` and `/etc/qubes/policy.d/*`. **Live bare-metal update (11 Dec 2026):** `H02-02` (`sys-gui` and `sys-gui-gpu` `ask` target & `icons` scoping, [#11367](https://github.com/QubesOS/qubes-issues/issues/11367) / PR [`qubes-core-qrexec#260`](https://github.com/QubesOS/qubes-core-qrexec/pull/260)) was reproduced and verified pre/post-fix on bare-metal Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1.fc41`, [`Trace 59`](../../traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt)); live end-to-end `RemoteVM` (`H02-01`) remains unit-test verified, and `H02-05` was tested live on `dom0` and refuted. |
| **Affected packages** | `qubes-core-qrexec` (`origin/HEAD` `662cbf08f743`, live `qubes-core-qrexec-dom0-4.3.15-1.fc41`) |
| **Adversarial review** | Hunter [`h02-qrexec-policy`](../../verification/adversarial-review/third-pass/h02-qrexec-policy-result.json) -> Opposite-family verifier [`v02-qrexec-policy`](../../verification/adversarial-review/third-pass/v02-qrexec-policy-verdict.json) (`4 CONFIRMED_NON_QSB`, `1 REFUTED`) |
| **Reproducers** | [`reproducers/H02-01-to-04-qrexec-policy/`](../../reproducers/H02-01-to-04-qrexec-policy/) (`test_h02_findings.py`, `fuzz_policy_invariants.py`) |
| **Verified `main` & `release4.3` fixes** | [`h02-qubes-core-qrexec-policy-main.patch`](../../patches/verified/core-python/h02-qubes-core-qrexec-policy-main.patch) / [`r43`](../../patches/verified/core-python/h02-qubes-core-qrexec-policy-r43.patch) (paired with [`11317a`](../../patches/verified/core-python/11317a-qubes-core-admin-tag-created-vm-with-main.patch) `SystemInfoCache` `DispVM.template` export & `uuid:` normalization: [index & logs](../../patches/verified/core-python/README.md); earlier [`07-qubes-core-qrexec`](../../patches/third-pass/07-qubes-core-qrexec-policy-fixes.patch)) |

## Plain-English summary

Four policy-evaluation and execution bugs in `qubes-core-qrexec` affect opt-in Qubes 4.3 features (`RemoteVM`, non-dom0 `GuiVM`) and custom administrator deny rules:

1. **RemoteVM target selection and `target=` redirects are overwritten by the caller's untrusted target, and `dom0` calls lose `policy_source=` (`H02-01`):** When a qube invokes an `ask` service (such as `qubes.OpenInVM` or `qubes.Filecopy`) with intended target `remote-vault`, the `dom0` confirmation prompt never shows the caller's intended target. Even if the user picks `remote-disposable` in the dialog — or policy redirects via `allow target=remote-disposable` — `AllowResolution.execute()` still formats the relayed service string with the untrusted `request.target` (`remote-vault`). Separately, when a RemoteVM calls a `dom0`-targeted RPC through its relay qube, `AllowResolution.execute()` omits `policy_source=`, so `dom0` executes the service believing the local `relayvm` made the call (and a compromised `relayvm` can bypass `relay-vm dom0 deny` for RemoteVMs it relays).
2. **A compromised opt-in `GuiVM` (`sys-gui*`) can silently approve `ask` prompts targeting `dom0`-managed `vault` and sees the full `dom0` VM list (`H02-02`):** Although `policy.EvalGUI` checks that a GuiVM manages both source and target, `AgentAskResolution.execute()` sends `policy.Ask` solely to the source qube's GuiVM with an unfiltered `targets_for_ask` list (including `dom0`-managed `vault`) and an `icons` map exposing every VM in `system_info` (including hidden `internal=1` preloaded disposables). A compromised `sys-gui*` can immediately reply `allow:vault` and execute `@anyvm @anyvm ask` services inside `vault` with zero prompt in `dom0`.
3. **Documented `@dispvm:<template>` and `@dispvm:@tag:<tag>` source rules never match any DisposableVM (`H02-03`):** The policy documentation and Policy Editor GUI list `@dispvm:<template>` and `@dispvm:@tag:<tag>` as valid source-qube tokens, and `qubes-policy-lint` accepts them without error, but `DispVMTemplate.match()` and `DispVMTag.match()` always return `False` for plain-string source names (`disp1234`, `sys-usb`). Any administrator deny rule written with that syntax silently fails open.
4. **`@dispvm:uuid:<uuid>` deny rules never match `@dispvm`, and late keyword expansion leaves denied targets in `ask` prompts (`H02-04`):** A missing `[8:]` prefix slice makes `@dispvm:uuid:<uuid> deny` fail to match `@dispvm` calls, and normalizing `@dispvm`/`@adminvm` *after* the reversed-rules loop in `collect_targets_for_ask()` leaves explicitly denied disposable templates or `dom0` in the `ask` target list.

## Technical details

### 1. RemoteVM target substitution & missing `policy_source=` (`H02-01`)

- **Code paths:** `qubes-core-qrexec/qrexec/policy/parser.py:795-805, 849-858`, `daemon/qrexec-daemon.c:1207-1255`, `agent/qrexec-client-vm.c:110, 266-267`, `qrexec/tools/qrexec_policy_exec.py:94-101` (verified identical in live `4.3.15`).
- **Part A (target override):** At `parser.py:849`, `AllowResolution.execute()` computes `service = f"{transport_rpc}+{request.target}+{request.service}{request.argument}"` using caller-controlled `request.target` instead of `uuid_to_name(domains, self.target)`. Independent parser run: `AskResolution.handle_user_response(True, 'remote-disposable').execute()` returned `service=qubesair.SSHProxy+remote-vault+qubes.OpenInVM+` with `target=relay-vm`; a policy rule `allow target=remote-disposable` produced the same bypass.
- **Part B (dom0 attribution confusion):** At `parser.py:795-805`, the `is_dom0(target)` branch returns without appending `policy_source={request.source}` (unlike lines `820-821`, `860-861`, `873-874`). `qrexec-daemon.c:1221-1225` therefore sets `source_domain = remote_domain_name` (the `relayvm`). Negative control confirmed: explicit `remote-vault dom0 deny` still raises `AccessDenied`, and a `relayvm` can only impersonate RemoteVMs whose `relayvm` property points to it.

### 2. Opt-in `GuiVM` unilateral `policy.Ask` approval targeting `vault` (`H02-02`)

- **Code paths:** `qrexec/tools/qrexec_policy_exec.py:61-117`, `qrexec/tools/qrexec_policy_daemon.py:247-260`, `qrexec/policy/parser.py:939-944` (verified identical in live `4.3.15`).
- **Root cause:** `policy.EvalGUI` enforces `'guivm-' + remote_domain` on both source and intended target, whereas `AgentAskResolution.execute()` looks up only `guivm = domains[self.request.source]['guivm']`, populates `params['icons']` from every domain in `system_info['domains']`, and sends unfiltered `targets_for_ask`. `handle_user_response()` checks only membership in that unfiltered list and proceeds to `execute()` with no second policy pass.
- **Verification:** `test_h02_02_guivm_unilateral_ask_approval_into_dom0_vault_and_vm_leak` confirmed that `handle_request(source='untrusted', intended_target='vault', service_and_arg='qubes.OpenInVM+')` invoked `policy.Ask` on `sys-gui`, exposed `vault` and `disp-preload-hidden` in `params['icons']`, and returned `result=allow\ntarget=vault` with zero call to `dom0`. On 11 December 2026, bare-metal Qubes OS 4.3.2 ([`Trace 59`](../../traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt)) reproduced this live on stock `4.3.15-1.fc41` (call into `dom0`-managed `vault` allowed unilaterally by `sys-gui*`) and confirmed [`03-qubes-core-qrexec-guivm-ask-scope.diff`](../../patches/verified/baremetal-and-community-20261211/03-qubes-core-qrexec-guivm-ask-scope.diff) (PR [`qubes-core-qrexec#260`](https://github.com/QubesOS/qubes-core-qrexec/pull/260), `422` `pytest` tests, `pylint 10.00/10`) refuses the call in both `sys-gui-gpu` and `sys-gui` layouts.

### 3. `@dispvm:<template>` and `@dispvm:@tag:<tag>` Source tokens silently fail open (`H02-03`)

- **Code paths:** `qrexec/policy/parser.py:628-654, 675-702, 1601`, `doc/multifile-policy.markdown:43-44`.
- **Root cause:** Both `DispVMTemplate.match()` (line `651`) and `DispVMTag.match()` (line `690`) return `False` when `not isinstance(other, DispVMTemplate)`. `Rule.is_match_but_target()` passes plain string `request.source` (e.g. `'disp1234'`), and `system_info` does not even include a DispVM's template.
- **Verification:** `qubes-policy-lint` accepted `@dispvm:default-dvm` and `@dispvm:@tag:untrusted-dvm-tag` source deny rules with 0 errors, yet `Policy.evaluate()` allowed `disp1234` through to fallback `allow` (negative control: literal `disp1234` source deny raised `AccessDenied`).

### 4. `@dispvm:uuid:` prefix bug & late normalization in `collect_targets_for_ask()` (`H02-04`)

- **Code paths:** `qrexec/policy/parser.py:646-650, 1880-1918` (verified identical in live `4.3.15`).
- **Root causes:**
  1. In `DispVMTemplate.match()` (`parser.py:646-650`), when matching against `@dispvm`, `match_strings(system_info['domains'], self, other_template)` passes strings **with** the `@dispvm:` prefix still attached (unlike line `653` which slices `[8:]`). Because `'@dispvm:uuid:<uuid>'` does not start with `'uuid:'`, `match_strings()` falls back to literal string comparison and returns `False`, bypassing `@dispvm:uuid:<uuid> deny` on a direct `@dispvm` call. *(Verifier correction noted: bare `work @dispvm deny` DOES block a direct `@dispvm` invocation; the direct zero-interaction bypass applies specifically to `@dispvm:uuid:<uuid>` denies.)*
  2. In `AbstractPolicy.collect_targets_for_ask()` (`parser.py:1880-1918`), `@dispvm -> @dispvm:<default_dispvm>` and `@adminvm -> dom0` normalization happens **after** the reversed-rules `difference_update()` loop. Consequently: `work @dispvm:default-dvm deny` leaves `@dispvm` which later expands back to `@dispvm:default-dvm`; `work @dispvm deny` leaves `@dispvm:default-dvm`; and `work dom0 deny` above `@anyvm @adminvm ask` (or `work @adminvm deny` above `@anyvm * ask`) leaves `dom0` in `targets_for_ask`.
- **Verification:** Independently re-derived across all four shapes against the real parser and confirmed via `fuzz_policy_invariants.py` (936 combinations -> 163 bypasses pre-fix, 0 post-fix). Default `80-whonix.policy` (`@tag:anon-vm @anyvm deny`) expands both forms and is NOT bypassed.

---

## Explicit Retraction: `H02-05` (mid-paranoid-restore 30s auto-boot via `preload-dispvm-max`) — REFUTED

The hunter report originally proposed `H02-05` (`HIGH`, default install), claiming that setting `preload-dispvm-max=1` on a restored qube during `qvm-backup-restore --paranoid-mode` immediately boots a hidden networked DisposableVM **during** the restore window, breaking the paranoid-mode airgap.

**Opposite-family verifier `v02-qrexec-policy` disproved this live on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53`):**

1. **Baseline control:** Creating a halted `h02dvm` (`template_for_dispvms=True`) and setting `preload-dispvm-max=1` caused `qubesd` to create and start `disp9492` within ~8 seconds.
2. **Decisive live disproof:** Adding the tag `backup-restore-in-progress` (which every VM created during `--paranoid-mode` carries via `tag-created-vm-with`) and re-setting `preload-dispvm-max=1` caused `qubesd` to log:
   ```text
   vm.disp2859: Starting qube disp2859
   ERROR: vm.disp2859: Start failed: Restore of this domain in progress, cannot start
   ```
3. **Why containment held mid-restore:** `DispVM.__init__` (`qubes/vm/dispvm.py:390-421`) copies template tags (`self.tags.update(template.tags)`), so the preloaded `dispXXXX` inherits `backup-restore-in-progress`, and `BackupRestoreExtension.on_domain_pre_start()` (`qubes/ext/backup_restore.py:27-38`) blocks starting any domain with that tag.

`H02-05` is therefore **RETRACTED** as a mid-restore paranoid-mode airgap escape. *(What DOES remain real — and was separately verified by `v05b-backup-restore` — is that `preload-dispvm-max` and `autostart` are NOT stripped when `finalize_tags()` removes `backup-restore-in-progress`, causing hidden preloaded DispVMs to boot automatically **immediately during non-paranoid restore** or **after paranoid restore** on suspend/resume, `qubesd` restart, or property changes; see [`RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md`](../retracted/RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md).)*

## Am I affected? (Safe `dom0` self-check)

```bash
# 1. Check whether you use opt-in RemoteVMs (H02-01) or non-dom0 GuiVMs (H02-02):
qvm-ls -O NAME,CLASS,GUIVM | grep -Ev '^(NAME|dom0)\b.*dom0$'

# 2. Check whether any custom policy uses @dispvm: as a source (H02-03) or @dispvm:/dom0/@adminvm deny rules (H02-04):
grep -rnE '@dispvm:|@adminvm' /etc/qubes/policy.d/ | grep -E '\bdeny\b|^\S+\s+\S+\s+@dispvm:'
```

If both commands return no non-default entries, default Qubes OS 4.3.2 behavior is unaffected.

## Fix and post-mitigation verification

- **Permanent fix:** Verified split patches [`h02-qubes-core-qrexec-policy-main.patch`](../../patches/verified/core-python/h02-qubes-core-qrexec-policy-main.patch) / [`r43`](../../patches/verified/core-python/h02-qubes-core-qrexec-policy-r43.patch) (paired with [`11317a`](../../patches/verified/core-python/11317a-qubes-core-admin-tag-created-vm-with-main.patch); superseding earlier [`07-qubes-core-qrexec-policy-fixes.patch`](../../patches/third-pass/07-qubes-core-qrexec-policy-fixes.patch)) fix all four issues (`self.target` resolution + `policy_source=` for `dom0` in `AllowResolution.execute()`, GuiVM target + icon filtering in `AgentAskResolution.execute()`, `@dispvm:` source resolution / rejection, `[8:]` prefix slicing in `DispVMTemplate.match()`, and per-rule `@dispvm`/`@adminvm` normalization inside `collect_targets_for_ask()`).
- **Verify after patching:** Run `pytest -v reproducers/H02-01-to-04-qrexec-policy/test_h02_findings.py` and `python3 reproducers/H02-01-to-04-qrexec-policy/fuzz_policy_invariants.py`.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class A2 (`0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts, `0` dynamic-code sinks across 249 Python files / 91,373 LOC; `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: across `qrexec` policy, U2F/CTAP, USB proxy, Split-GPG2/`gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, PDF/image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM, untrusted cross-qube inputs cannot hijack `RIP` or trigger hidden shell/delegate code execution. `elf_cfg_check.py --assert-zero-indirect-calls` verified **`0` dynamic indirect calls/jumps** across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`); `py_ast_boundary_check.py` scanned **249 Python files (`91,373` LOC)** (`0` `eval`/`exec`/`pickle`, `0` `CFUNCTYPE` callbacks); all **24 shell scripts** have **`0` `eval` calls**; and obscure-mechanism suite [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`) proved immunity to Shellshock/`LD_PRELOAD`, GraphicsMagick `msl:`/`ephemeral:`/`-write`, `-oProxyCommand=`, `--checkpoint-action=`, and Qt/GTK markup links (`22/22` `pytest` + `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md) (JSON verdict: [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
  ```

