# Hardening findings in the qubes-ansible proxy strategy

The proxy strategy of qubes-ansible has four hardening gaps, none of them a security issue under the Qubes OS threat model: nothing from the management qube flows back into the variables in dom0, and the inputs involved come from the inventory of the administrator. The code is `main` at `81a852b5`, shipped as qubes-ansible 1.4.3. These non-security findings stay in this tracker because no user has reported them (verdicts in the [audit notes](../../docs/audits/exp-u45-2026-12-14.md)).

| Finding | Shown | Result |
|---|---|---|
| A variable marked `!unsafe` loses the mark on its way into the management qube and is evaluated there as a template | live, bare metal before and the virtual machine after | before: `EVAL=UNSAFE_EVALUATED_IN_DISPMGMT_UID=1000`; after: the template text printed as it is |
| A `group_vars` file encrypted as a whole with `ansible-vault` reaches the management qube decrypted, without `qubes_proxy_pass_vault_secret` | live, bare metal | `FILE_VAULT=FILE_VAULT_SECRET_SHOULD_NOT_LEAK` printed inside the management qube |
| The output filter in dom0 is quadratic in the size of the output, and it passes carriage return, backspace and bell through | timing on bare metal, and a live run | 500 KB of output: 8.2 s before, 0.04 s after; `\r`, `\b` and `\a` kept by the filter |
| When `ansible-playbook` in dom0 is killed with SIGKILL, the temporary policy file keeps its allow rules | live, in the virtual machine | the seven rules for `disp-mgmt-ssh-work` still present after the kill; a graceful mid-play shutdown of the target removed them |

## 1. `!unsafe` is lost

The strategy writes the target's merged variables to `host_vars/<target>.yaml` with Ansible's YAML dumper and sends the file to the management qube. On ansible-core 2.16 the dumper writes an `AnsibleUnsafeText` value as a plain string, so the `!unsafe` tag is gone when the file is read again, and the management qube evaluates the value as a Jinja2 template. The management qube evaluates administrator-supplied values from dom0's inventory or a task run in dom0, inside the qube that already manages the target.

Bare metal, qubes-ansible 1.4.3 (`logs/baremetal-stock-unsafe-and-file-vault.log`): a fact set in dom0 as `!unsafe "{{ lookup('pipe', ...) }}"` ran in the management qube:

```text
TASK [Show what disp-mgmt evaluates untrusted_fact to] *************************
    "msg": "EVAL=UNSAFE_EVALUATED_IN_DISPMGMT_UID=1000 | FILE_VAULT=FILE_VAULT_SECRET_SHOULD_NOT_LEAK"
```

With the patch, in the virtual machine (`logs/lab-patched-unsafe.log`):

```text
TASK [Print untrusted_fact] ****************************************************
    "msg": "EVAL={{ lookup('pipe', 'echo UNSAFE_EVALUATED') }}"
```

The first version of the patch failed on bare metal with `TypeError: value must be a string` from the C emitter of libyaml on Fedora 41 (`logs/baremetal-first-patch-failed.log`). The version in `patch/` passes the plain string to the emitter and ran in the virtual machine. On ansible-core 2.19 and later, Ansible's data tagging keeps a reloaded plain string untrusted, so the patch leaves the dumper alone there.

## 2. A whole-file vault reaches the management qube decrypted

`group_vars` files encrypted as a whole are decrypted by Ansible's loader before the strategy collects the variables, so the decrypted values go into `host_vars/<target>.yaml` for every target that the group covers, whether or not the play passes a vault secret to the management qube. Inline `!vault` values stay encrypted. The bare-metal run printed `FILE_VAULT=` inside the management qube of `clean-target` with `qubes_proxy_pass_vault_secret` unset. A user who keeps secrets for more than one qube in one such file should move them to per-host files or inline `!vault` values. The management qube of each target then sees only the values of that target.

## 3. The output filter

`filter_control_chars()` in dom0 walks the management qube's output one byte at a time, slicing the remaining bytes and appending to an immutable buffer, so its time grows with the square of the size. It keeps `\a`, `\b` and `\r`, which let the output rewrite lines on the administrator's terminal. Direct calls on buffers of these sizes, on bare metal with KSM off (session log, `PHASE_D (H2 & H3)`):

| Size | 1.4.3 | with the patch |
|---|---|---|
| 50 KB | 0.0566 s | 0.0038 s |
| 200 KB | 0.8773 s | 0.0155 s |
| 500 KB | 8.2173 s | 0.0394 s |
| 5 MB | not measured | 0.3980 s |

The patch walks the bytes with an index and a `bytearray`, keeps the same escape sequences (SGR reset and the 16 foreground colours) and replaces `\a`, `\b` and `\r` with `_`. A live play whose target printed an escape sequence and a bell shows the output as the plugin passes it to the console in both arms (`logs/lab-control-characters.log`): the qube's text arrived with the escape bytes written out as `\u001b` by the module's JSON, before filtering. A play that printed invalid UTF-8 failed on both arms with `Refusing to deserialize an invalid UTF`, the error of ansible-core 2.20 in the management qube, before the bytes reached dom0 (`logs/lab-finish.log`, section 5).

## 4. SIGKILL leaves the temporary policy in place

The strategy adds seven allow rules for the management qube to `/run/qubes/policy.d/30-qubes-ansible.policy`. SIGKILL skips the `finally` block that removes them. In the virtual machine (`logs/lab-finish.log`, section 5, and `logs/lab-sigkill.log`):

```text
--- policy active before SIGKILL ---
qubes.Filecopy        * disp-mgmt-ssh-work ssh-work allow
qubes.VMRootShell     * disp-mgmt-ssh-work ssh-work allow
qubes.VMShell         * disp-mgmt-ssh-work ssh-work allow
qubes.WaitForSession  * disp-mgmt-ssh-work ssh-work allow
admin.vm.CurrentState * disp-mgmt-ssh-work ssh-work allow target=dom0
admin.vm.List         * disp-mgmt-ssh-work ssh-work allow target=dom0
admin.vm.List         * disp-mgmt-ssh-work dom0 allow
--- policy leaked after SIGKILL ---
qubes.Filecopy        * disp-mgmt-ssh-work ssh-work allow
(the same seven lines)
```

The rules name the management qube, so they matter only together with the [name reuse](../QubesOS__qubes-ansible__unique-mgmt-dispvm/README.md): with a fixed name, a qube planted under it inherits the rules until the next reboot or the next run. When the target ran `poweroff -f` mid-task, the `finally` block ran: the play failed with `vchan connection closed early` and the policy file was empty afterwards (`logs/lab-mid-play-poweroff.log`, and the empty `--- 30-qubes-ansible.policy after mid-play shutdown ---` block). Both bare-metal attempts failed before the play started because the previous test left a vault file (`Attempting to decrypt but no vault secrets found` in the session log), and shows nothing.

## Unit tests

`tests/test_proxy_dumper_filter_units.py` checks the dumper and the filter. `tests/pytest-before-after-reverted.log` is the run on `main`, with the patch and with the patch reverted, together with the tests of the [name reuse fix](../QubesOS__qubes-ansible__unique-mgmt-dispvm/README.md). `black -l 80 --check` reported no change.

## Also checked

- The strategy guard, a gap an earlier audit recorded in this tracker: a play with `strategy: linear` and the connection `qubes` is refused in dom0 (`logs/strategy-guard/lab-short-connection-name.log`, rc 1), while the same play with the connection written as `qubesos.core.qubes` runs in dom0 (`logs/strategy-guard/lab-fqcn-connection.log`, rc 0). The collection's own test playbooks use that form.
- A qube whose GUI agent is stopped is still managed: the play ran with rc 0 in the virtual machine (`logs/triage/lab-issue-11268.log`), because the strategy uses `qrexec-client-vm` and never waits for a window. This is the setup of [qubes-issues#11268](https://github.com/QubesOS/qubes-issues/issues/11268), whose reporter used another connection plugin. The bare-metal attempt failed on the leftover vault file (`logs/triage/baremetal-issue-11268.log`).
- The two defects of [qubes-issues#10191](https://github.com/QubesOS/qubes-issues/issues/10191) (creation and label changes reported as unchanged) don't occur on 1.4.3, and a named disposable is created when `klass: DispVM` is passed, the case of [qubes-issues#10207](https://github.com/QubesOS/qubes-issues/issues/10207) (`logs/triage/lab-issues-10191-10207.log`). In that run, the diff of the label change also listed `netvm` going from `None` to `''` although the task asked for no network change, which suggests a small idempotency defect in how an empty `netvm` is compared. It was not tested on its own.

## Setup

The hosts, packages and name mapping are those of the [qubes-ansible proof](../QubesOS__qubes-ansible__unique-mgmt-dispvm/README.md#setup) (bare metal, boot ID `3b9fd373-...`) and of the [collection proof](../QubesOS__qubes-ansible-collections__policy-and-playbook-bugs/README.md#setup) (the virtual machine, boot ID `7d2bc330-...`). The only timing test measured the filter on bare metal with KSM off. In the virtual machine KSM was on in the KVM host, which matters for timing and memory only. `logs/lab-control-characters.log` quotes the control-character output. The raw bytes aren't included.

## Not tested

- The patch on bare metal after its libyaml fix: the fixed version ran only in the virtual machine.
- The 5 MB case on 1.4.3.
- A hostile target that produces output while dom0 runs on ansible-core 2.19 or later.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5 (source and the finder's logs, not re-run), this page by Claude Fable 5.2.

Written with AI assistance.
