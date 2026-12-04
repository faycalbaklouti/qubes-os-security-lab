# Hostile review of lane-s5a: 13 non-AEM patches

- **Reviewer:** opposite-family verifier (`anthropic/claude-opus-5-5`), 2026-12-04
- **Scope:** the 13 non-AEM patches in `lane-s5a/patches/` (`qubes-antievilmaid` skipped as instructed), their `findings.md` sections, and their tests.
- **Rules kept:** nothing written to `tracker/`, `repos/`, `lane-s5a/`, or dom0. All work is in this directory, using fresh `git clone --shared` copies and throwaway containers.
- **Upstream freshness:** all 13 repos in `/srv/qubes-lab/repos/` matched `git ls-remote <origin> HEAD` at review time. The lane's base SHAs are still current.

## Bottom line

**Two patches introduce regressions and one ships a fix that doesn't work in production. All three need a small follow-up before publication** (fix diffs are in `fixes/` and inline below):

1. **`qubes-mgmt-salt` `ssh-wrapper`.** The lane removed upstream's `; exit` guard. Now, when the target path can't be written, the copy reports success and the file contents run as **root shell commands** in the target VM. Upstream did not do this.
2. **`qubes-ansible` `put_file`.** The lane's `exec cat > …` fix only works under `/bin/sh`. `qubes.VMShell`/`VMRootShell` actually run `/bin/bash`, which still runs the payload. The lane test passed only because its stub used `/bin/sh`.
3. **`qubes-remote-support`.** Upstream's own CLI form `--vm-name <vm>` (commit `a7e0dff`) now sets the VM name to the literal `--vm-name`. Valid dotted VM names are rejected.

**Three security claims are refuted by real-software runs:** dom0-qvm "dom0 shell injection", base-config "`user-dirs` state fails", and qubes-ansible "`qubes_dom0_update` reports success on error".

**Three severities are downgraded:** sys-gui `123456` (HIGH → LOW), remote-support (HIGH → MEDIUM), qubes-ansible (HIGH → MEDIUM).

**Seven repos pass:** ansible-collections, mgmt-salt-base, mgmt-salt-base-topd, qubes-salt, dist-upgrade, anaconda-addon (stacks cleanly on the tracker patch), tpm-extra.

**QSB bar:** none of the 13 meets it. I agree with the lane's non-QSB placement.

**No live dom0 test was run by this review.** One read-only dom0 query collided on the shared console (see the section on the live lab).

## Verdict table (most important first)

| # | Repo | Verdict | Plain-English reason | Action |
|---|---|---|---|---|
| 1 | `qubes-mgmt-salt` | **REGRESSION** (in `ssh-wrapper`); composition with tracker PASS | The lane removed the `; exit` safety. A failed copy now returns success and runs the file as root commands in the target VM. | Apply `fixes/qubes-mgmt-salt.on-top-of-lane.diff` |
| 2 | `qubes-ansible` | **DOWNGRADE HIGH→MEDIUM**; `put_file` fix **INEFFECTIVE**; dom0_update claim **REFUTED** | The VM shell is bash, so the `exec` fix doesn't stop payload execution. A non-zero `rc` already fails the Ansible task. The FQCN guard bypass is real. | Apply `fixes/qubes-ansible.on-top-of-lane.diff` |
| 3 | `qubes-remote-support` | Core claim **CONFIRMED**, **DOWNGRADE HIGH→MEDIUM**, **REGRESSION** in arg parsing | Password login really stays on in F41 sshd. The new arg parsing breaks `--vm-name X` and dotted names. | Apply `fixes/qubes-remote-support.on-top-of-lane.diff` |
| 4 | `qubes-mgmt-salt-dom0-virtual-machines` | **DOWNGRADE HIGH→LOW**; patch OK with one latent defect | Standard installs force a dom0 password, and upstream never sends the pillar to sys-gui-vnc. The patch is correct apart from a broken (unreachable) shell-escape. | Optional `fixes/qubes-mgmt-salt-dom0-virtual-machines.on-top-of-lane.diff` |
| 5 | `qubes-mgmt-salt-dom0-qvm` | Security claim **REFUTED**; functional fixes PASS | Real Salt never used a dom0 shell. The patch changes how `qvm.run` hands multi-word commands to the VM, which must be documented. | Fix commit message / claim |
| 6 | `qubes-mgmt-salt-base-config` | **REFUTED** | Real Salt (3007.5 and Qubes 3007.15) applies upstream `qubes.user-dirs` cleanly: 7/7 states OK. | Drop the bug claim (cleanup only) |
| 7 | `qubes-salt` | **PASS** (LOW) | `parallel: True` states really crash on Qubes Salt 3007.15; fixed. RPM/Deb parity holds. | — |
| 8 | `qubes-dist-upgrade` | **PASS** (LOW) | Stale first/last `.rpmsave` files really overwrite live policies; fixed. | — |
| 9 | `qubes-mgmt-salt-base-topd` | **PASS** (LOW) | Real topd can't disable a dangling top upstream; fixed. | — |
| 10 | `qubes-ansible-collections` | **PASS** (LOW) | Both playbook bugs reproduced with real `ansible-playbook`; fixed. | — |
| 11 | `qubes-anaconda-addon` | **PASS** (LOW), stacks on tracker | 12/12 tests on tracker+lane. One small edge case noted. | Optional one-liner |
| 12 | `qubes-mgmt-salt-base` | **PASS** (LOW) | Python 3.13 / Salt 3006+3007 crashes in rarely used helpers; fixed. | — |
| 13 | `qubes-tpm-extra` | **PASS** (LOW) | Malformed args no longer extend PCR 0 or 4294967295. The only caller is unaffected. | — |

Evidence tier for every row: executable checks against real software (Salt 3007.5/3007.15, ansible-core 2.16.14, Fedora 41 `sshd`, bash 5.2, the qrexec policy parser, libdnf5) in throwaway containers. None of this is a live dom0 test.

---

## 1. `qubes-mgmt-salt`: REGRESSION in `ssh-wrapper`; composition PASS; temp-dir claim downgraded

**Regression.** `ssh-wrapper scp` is used by salt-ssh inside the management DispVM to copy files into the target VM through `qubes.VMRootShell`, which runs `/bin/bash`.

- Upstream sent `cat > "PATH"; exit` + data. If the redirection fails, `exit` stops the shell.
- The lane sends `exec cat > 'PATH'` + data with no exit. Bash (non-POSIX mode) keeps reading stdin after a failed `exec` redirection, so the file contents run as root commands and the call returns 0.

Reproducer: `tests/ssh_wrapper_scp.sh` (stub `qrexec-client-vm` = `exec /bin/bash`). Log: `logs/mgmt-salt-ssh-wrapper-scp.log`.

```
upstream  missing-dir: rc=1 payload_executed=no
patched   missing-dir: rc=0 payload_executed=YES      <- lane regression
fixed     missing-dir: rc=1 payload_executed=no
fixed     normal-copy: rc=0 content_ok=yes
fixed     colon-path : rc=0 content_ok=yes            <- keeps the lane's ':' fix
```

The lane's test missed this because its stub ran `/bin/sh` (POSIX mode exits on a failed `exec` redirection) and it had no missing-directory case.

Surgical fix (`fixes/qubes-mgmt-salt.on-top-of-lane.diff`, applies on lane and on tracker+lane):

```diff
--- a/ssh-wrapper
+++ b/ssh-wrapper
@@ -74,7 +74,9 @@
     (dst_host, dst_path) = args[1].split(':', 1)
     with open(src_path, 'rb') as src_f:
         source_content = src_f.read()
-    remote_cmd = 'exec cat > {}\n'.format(shlex.quote(dst_path)).encode()
+    # bash (qubes.VMRootShell) keeps reading stdin as commands if the
+    # redirection fails, even with exec; stop explicitly.
+    remote_cmd = 'exec cat > {} || exit 1\n'.format(shlex.quote(dst_path)).encode()
```

**Composition with `tracker/patches/qubes-mgmt-salt.patch`: PASS.**

- Both apply orders succeed and produce byte-identical trees.
- The lane only ran `git apply --check`. Its own test fails on the stacked tree (`KeyError: 'disp-mgmt-work-<hex>'`) because its fixture hardcodes the old DispVM name.
- With the fixture fixed (stub `add_new_vm`, `tests/test_qubes_mgmt_salt_stackfixture.py`), tracker+lane and tracker+lane+fix pass 3/3, including the tracker's collision test (`logs/mgmt-salt-stack-tests-fixture.log`).

**Temp-dir / "unmasked pillar secrets" claim: downgraded to hygiene.** `mkdtemp()` directories are 0700 and root-owned in dom0's tmpfs `/tmp`, so only dom0 root can read them. No boundary is crossed. Real `pillar.items` exits 0 even when pillar rendering fails (`logs/mgmt-salt-pillar-items-rc.log`), so the lane's new returncode check never breaks normal runs.

## 2. `qubes-ansible`: DOWNGRADE HIGH→MEDIUM

**`put_file` fix is ineffective.** `qubes.VMShell` and `qubes.VMRootShell` are `exec /bin/bash` (qubes-core-agent-linux). Bash keeps going after a failed `exec` redirection (`tests/bash_exec_redir.sh`, `logs/ansible-put_file-bash-exec.log`):

```
Fedora 41  bash 5.2.32  /bin/bash  exec cat > '/nonexistent/dir/f'   rc=0 stdout=[PAYLOAD-EXECUTED-AS-SHELL]
Debian 13  bash 5.2.37  /bin/bash  exec cat > '/nonexistent/dir/f'   rc=0 stdout=[PAYLOAD-EXECUTED-AS-SHELL]
(/bin/sh, i.e. POSIX mode / dash, does exit - this is what the lane's stub modelled)
```

I made a transport-faithful copy of the lane test with the stub set to `exec /bin/bash` (`tests/test_qubes_ansible_bash_transport.py`, `logs/ansible-put_file-transport-matrix.log`):

```
up  /sh-stub(lane)            FAILED     up  /bash-stub(real VMShell)  FAILED
pa  /sh-stub(lane)            passed     pa  /bash-stub(real VMShell)  FAILED   <- lane fix does not work
fx  /sh-stub(lane)            passed     fx  /bash-stub(real VMShell)  passed
```

Impact on its own is LOW. The content comes from the Ansible controller, it only runs inside the target VM as the connection user, and Ansible normally writes into a freshly created remote tmp directory.

Surgical fix (`fixes/qubes-ansible.on-top-of-lane.diff`). With it, the full lane suite passes 10/10 including the bash-transport copy (`logs/ansible-full-matrix.log`):

```diff
--- a/ansible_collections/qubesos/core/plugins/connection/qubes.py
+++ b/ansible_collections/qubesos/core/plugins/connection/qubes.py
@@ -175,7 +175,11 @@
-        retcode, _, _ = self._qubes(f"exec cat > {shlex.quote(out_path)}\n", source_data)
+        # qubes.VMShell runs bash, which keeps reading stdin as commands when
+        # the redirection fails, even with exec; stop explicitly.
+        retcode, _, _ = self._qubes(
+            f"exec cat > {shlex.quote(out_path)} || exit 1\n", source_data
+        )
```

(`exec_command` has the same "command then stdin data" pattern when the interpreter fails to start. The lane didn't touch it; noted, not requested.)

**`qubes_dom0_update` "reports failed: false on error": REFUTED.** ansible-core 2.16.14 `task_executor.py:724-730` sets `failed=True` whenever `rc` is non-zero and `failed` is missing. A module doing exactly what upstream does (`exit_json(msg=…, rc=1)`) shows `fatal: … FAILED!` (`logs/ansible-exit_json-rc1-semantics.log`). So `exit_json` → `fail_json` is a cosmetic API cleanup.

The `self.dnf_conf.config_file_path` → `self.conf.config_file_path` fix is valid: on python3-libdnf5 5.2.17, `ConfigMain.config_file_path` exists (`/etc/dnf/dnf.conf`), while upstream dereferences `None`.

**FQCN strategy-guard bypass: CONFIRMED** with real `ansible-playbook` (upstream fails the lane test, lane passes). The README documents both `qubesos.core.qubes` and `qubes`, and the guard is a documented safety net. It only matters when the admin overrides the default `qubes_proxy` strategy, hence MEDIUM.

**`update-ansible-default-strategy` `.rpmsave` overwrite: CONFIRMED.**

**21-char `disp-mgmt-*` collision: CONFIRMED by code.** Per-host executors run concurrently in a fork pool with deterministic, truncated names. The lane's random suffix is fine. I checked and dismissed an orphan-DispVM concern: qubesd already deletes an `auto_cleanup` DispVM whose start fails (core-admin `qubes/vm/dispvm.py` ~1199-1214).

**"World-writable /tmp vault tar": informational.** The file is created 0600, dom0 is single-user, and `fs.protected_regular` applies. The change is harmless hygiene.

**Fact check:** `tests/qubes/test_module_dom0_update_units.py` has **26** tests, not "31/31". 26/26 pass on upstream (original tests) and on the lane tree (two tests edited to expect failure).

## 3. `qubes-remote-support`: core claim CONFIRMED, DOWNGRADE HIGH→MEDIUM, REGRESSION

**Confirmed with real Fedora 41 `openssh-server-9.9p1-4` `sshd -T`** (container; `logs/remote-support-sshd-matrix.log`). After upstream `dom0_sshd_hardening`, `passwordauthentication yes`: the `sed` only rewrites the `#PasswordAuthentication yes` comment. The lane makes it `no`.

**Correction:** `kbdinteractiveauthentication` is already `no` on stock F41 (`50-redhat.conf` sets `ChallengeResponseAuthentication no`). It is not `yes` as the lane claims.

**Severity.** dom0:22 is reachable only through the `qubes.ConnectTCP+22` policy from the Whonix gateway, and the onion service uses Tor client authorization (`client=1 anon-auth-autogen`). The realistic attacker is a compromised `sys-whonix` guessing the dom0 user's password during an active support session. That needs an opt-in package, an active session, and a weak password, so MEDIUM, non-QSB. This is a config-evaluation check, not a live session.

**Also confirmed** (`logs/remote-support-args-cleanup.log`):

- The GUI passes the VM as `$1` while the scripts read `$2`, so the GUI choice is ignored.
- `authorized_keys` without a trailing newline gets merged, and then `,+1 d` deletes both user keys.
- Policy cleanup by substring leaves `my-` behind.

The lane fixes all three.

**Regressions in the lane patch:**

- **`--vm-name X` is broken.** Upstream commit `a7e0dff` defines `--vm-name <vm>` (`$1=--vm-name`, `$2=<vm>`). `${1:-${2:-…}}` yields `vm_name=--vm-name`, which also passes the new validation. `start` would then write `--vm-name dom0 allow,target=dom0` into the policy and fail at `qvm-check`. The real qrexec parser accepts that line as an inert rule (`logs/remote-support-policy-parse.log`), so there is no policy-wide outage.
- **Valid Qubes names containing `.` are now rejected.**
- **Gap (not new):** `start` still checks the policy with a substring `grep`. If `my-sys-whonix …` exists, the `sys-whonix` line is never added and remote support silently fails.

```
patched  start args=[--vm-name sys-whonix-2] -> vm_name=--vm-name     rc=0
patched  start args=[sys.whonix-2]           -> ERROR: invalid vm_name rc=1
fixed    start args=[--vm-name sys-whonix-2] -> vm_name=sys-whonix-2   rc=0
fixed    start args=[sys.whonix-2]           -> vm_name=sys.whonix-2   rc=0
```

Surgical fix (`fixes/qubes-remote-support.on-top-of-lane.diff`). The same preamble change goes in `start`, `status`, and `stop`. The lane's 3 tests still pass (`logs/remote-support-lane-tests-up-pa-fx.log`) and shellcheck warning counts are unchanged (28 pre-existing).

```diff
-vm_name="${1:-${2:-sys-whonix}}"
+if [ "${1:-}" = "--vm-name" ]; then
+    vm_name="${2:-}"
+else
+    vm_name="${1:-}"
+fi
+vm_name="${vm_name:-sys-whonix}"
 case "$vm_name" in
-    *[!A-Za-z0-9_-]*|"") echo "ERROR: invalid vm_name: $vm_name" >&2; exit 1 ;;
+    [!A-Za-z]*|*[!A-Za-z0-9_.-]*) echo "ERROR: invalid vm_name: $vm_name" >&2; exit 1 ;;
 esac
@@ dom0_rpc_policy_setup() (start)
-    if grep --quiet "$append_string" /etc/qubes-rpc/policy/qubes.ConnectTCP+22 ; then
+    if grep -Fxq -- "$append_string" /etc/qubes-rpc/policy/qubes.ConnectTCP+22 ; then
```

**Notes (no change required):**

- A pre-existing, lexically earlier drop-in such as `00-local.conf` with `PasswordAuthentication yes` still wins over `00-qubes-remote-support.conf` (case C in the sshd matrix). Suggest a fail-closed check: `sudo sshd -T | grep -qx 'passwordauthentication no' || exit 1`.
- The drop-in stays after `stop`; upstream's edit persisted too.
- The patch now really modifies `/etc/ssh/sshd_config`, so future openssh updates will produce `.rpmnew`.

## 4. `qubes-mgmt-salt-dom0-virtual-machines`: DOWNGRADE HIGH→LOW; patch OK

**What upstream really renders.** Setup: real Salt 3007.15 + Qubes patch series, Qubes `f_defaults.conf` (nodegroup `dom0: dom0`), the real `/srv/pillar/top.sls`, and real topd `top.enable … pillar=True`. Log: `logs/sys-gui-pillar-real-salt.log`.

| dom0 user's shadow field | `sys-gui-gpu` receives | `sys-gui-vnc` receives |
|---|---|---|
| `$y$…` (standard install) | dom0 hash (intended, per docs) | **nothing**; VM state falls back to `!` (locked), so the documented login is impossible |
| empty | `$1$eByLDWM4$…` = **123456** | nothing (`!`) |
| `!` | `''`, so `usermod -p '' user` gives an **empty password** | nothing |
| `!!`, `*`, `!$y$…` | pillar render error (dom0 and sys-gui-gpu); highstate fails closed | nothing |

**Corrections:**

- **`123456` only reaches `sys-gui-gpu`.** On upstream, `sys-gui-vnc` never gets this pillar, because of the very `.top` bug the lane fixed.
- **A standard Qubes 4.3 install is not affected.** The graphical installer forces a password (qubes-anaconda patch `0030`: `password_required` returns `True`). The lab dom0 user was also created by kickstart with `--password=…` (`/srv/qubes-lab/vm/oem/ks.cfg`, value not copied here).
- **In the empty case, dom0 itself is already passwordless.** So the practical impact is small and needs a non-standard account state.
- **`!` does not become `None` as the lane says.** Salt's loader returns `''`, which upstream turns into a passwordless VM user. That is worse than described, but still requires a non-standard locked dom0 account. The lane's quoting fixes it.

**Patched behavior (same log):** every variant is quoted correctly, empty becomes `!`, and sys-gui-vnc now receives the dom0 hash.

**Behavior changes to state in the commit message:**

- sys-gui-vnc now gets dom0's password hash, written into its `/rw/config/rc.local`. This matches the docs and what sys-gui-gpu already does.
- An empty dom0 password now means a locked GUI-VM user, i.e. no lightdm login. For sys-gui-gpu, which owns the only display, that is a lockout. Document it or make the state fail loudly.

**`qubesctl` not broken.** With real topd, state and pillar tops render for `dom0`, `sys-gui-gpu`, `sys-gui-vnc`, and the templates, and targeting is unchanged (`logs/sys-gui-statetop-real-salt.log`). The `qvm/sys-gui-gpu.top` key fix only takes effect when the template minion can see that pillar key. It is harmless and consistent with the vnc top.

**Latent defect in the patch.** The `getent` escape produces `getent shadow -- 'o'\"'\"'neil'`, which Salt's `shlex` split rejects with "No closing quotation" (`logs/sys-gui-getent-escape.log`). It only matters for account names containing `'`. Simplest fix: pass an argv list. Real-Salt results are identical for all six shadow variants (`logs/sys-gui-pillar-real-salt.with-fix.log`):

```diff
-{% set shadow_line = salt['cmd.run']("getent shadow -- '" ~ (user | replace("'", "'\\\"'\\\"'")) ~ "'") if user else '' %}
+{% set shadow_line = salt['cmd.run'](['getent', 'shadow', '--', user]) if user else '' %}
```

(Same line in `pillar/qvm/sys-gui-gpu.sls` and `pillar/qvm/sys-gui-vnc.sls`; `fixes/qubes-mgmt-salt-dom0-virtual-machines.on-top-of-lane.diff`.)

## 5. `qubes-mgmt-salt-dom0-qvm`: security claim REFUTED; functional fixes PASS

**No dom0 shell, ever.** Setup: real `salt-call` 3007.5, the real `ext_module_qvm` + `module_utils`, and a fake `/usr/bin/qvm-run` that logs its argv (`logs/dom0-qvm-real-salt-qvm-run.log`).

```
upstream  qvm-run saw: ['work','echo','hi;','touch','/tmp/DOM0_SHELL_RAN']   dom0 shell executed injected token: no
patched   qvm-run saw: ['work','echo hi; touch /tmp/DOM0_SHELL_RAN']         dom0 shell executed injected token: no
```

- Salt's `cmd.run_all` uses `python_shell=False` for cross-module calls. `cmdmod._python_shell_default` plus `shlex_split` behave identically in 3006.10 and 3007.15, and Qubes sets no `cmd_safe: False`. So the string is split and `qvm-run` is executed directly.
- The lane's test replaced `cmd.run_all` with `/bin/sh -c`, which is not Salt's behavior.
- `qvm.template_install` behaves the same: argv `["install","--quiet","fedora-41;","touch",…]`, no shell (`logs/dom0-qvm-real-salt-template-install.log`).

**`ModuleBase.run()` argv-list handling: PASS.** Lists are joined with `shlex.quote` and re-split by Salt, so argv is preserved exactly. All `create()` options are single `--key=value` tokens.

**Behavior change to document.** For `qvm.run` with a multi-word `cmd`:

- Upstream re-split it into COMMAND + ARGs, and R4.2+ `qvm-run` treats ARGs as `--no-shell`, i.e. exec.
- The lane passes one COMMAND string, so the **target VM's shell** interprets it (`echo hi; touch X` runs both commands in the VM).

This is not a dom0 issue and matches older `qvm-run` semantics, but it changes how existing user states behave. The only shipped usage is single-word (`tests/init.sls: cmd: gnome-terminal`).

**Real bugs, correct fixes:** the `'defualt'` typo, and the `template_installed` 1-tuple / annotation bugs.

## 6. `qubes-mgmt-salt-base-config`: REFUTED (no bug)

Upstream `state.sls qubes.user-dirs` applies cleanly: retcode 0, 7 states, 0 failed, both `top.sls` files created. Checked on Fedora's Salt 3007.5 and on Qubes' exact Salt 3007.15 + patches (`logs/base-config-user-dirs-real-salt*.log`).

- Salt falls back to the state ID when `- name:` is empty.
- Requisites match by `name` as well as ID, and `directory_srv_user_salt` has `name: /srv/user_salt`.

The patch is a harmless style cleanup. Do not publish it as a bug.

## 7. `qubes-salt`: PASS (LOW)

- I verified `salt-3007.15.tar.gz` against the repo's `.sha512` and applied the RPM patch series in spec order.
- **Upstream:** two `parallel: True` states both fail with `AttributeError: module 'datetime' has no attribute 'zoneinfo'` ("Parallel cache failure").
- **Lane's patched `0001`:** both states succeed (`logs/qubes-salt-parallel-live.log`).
- **Parity:** the RPM series (6 patches) and the Debian quilt `series` (11 patches, fuzz 0) apply in both versions and produce byte-identical `salt/state.py` and `salt/utils/pkg/rpm.py`. The two `0001` copies remain identical.
- **Nits:** `datetime.UTC` is valid on every build target (Python ≥ 3.11 on fc37+, bookworm, trixie, noble), so that hunk is harmless rather than a bug fix. The lines in 3007.15 are 2236/2256, not 2153/2173.

## 8. `qubes-dist-upgrade`: PASS (LOW)

Reproduced (`logs/dist-upgrade-rpmsave.log`):

- **Upstream** overwrites the live `a.Svc` and `z.Svc` (first and last in the list) with stale `.rpmsave` content.
- **Lane** keeps them, and `.rpmsave` files created by the upgrade itself are still restored.

`bash -n` passes for both scripts.

## 9. `qubes-mgmt-salt-base-topd`: PASS (LOW)

The lane's own test mocked `enabled()` and `prepare_paths()`, so I ran the real thing: Salt 3007.15 + the real topd module. I enabled a formula top, deleted the formula, then ran `top.disable` (`logs/topd-real-salt.log`).

- **Upstream:** returns `{}` and leaves the dangling link.
- **Lane:** `{"disabled": ["demo.top"]}` and the link is removed.

## 10. `qubes-ansible-collections`: PASS (LOW)

- Real `ansible-playbook`: upstream fails both tests, the lane passes both (`logs/ansible-collections-matrix.log`).
- `qubesos.core.qube` is a module, not a connection plugin.
- The README's `-e clients=work,personal` means every client uses the `default` agent, which matches the lane's normalization.

## 11. `qubes-anaconda-addon`: PASS (LOW), stacks on tracker

- Tracker patch then lane patch: clean. The lane also applies standalone.
- Tests on tracker+lane: 12/12 pass (9 tracker + 3 lane). Tracker-only fails the 2 new lane tests (`logs/anaconda-addon-stack-tests.log`).

**What I checked:**

- The TUI already imports `QubesData`.
- The proxy has no `BoolOptions`/`Seen` properties, so upstream's `apply()` crashes. All 13 bool properties have D-Bus setters, so the lane's fix holds.
- The service defaults `disp_preload` to `disp_preload_available`, so the first display is unchanged.

**Latent fixes (not reachable in the shipped flow):**

- A cold `get_templates_list()` isn't reachable upstream, because the service calls `is_template_rpm_available()` first, which fills the cache.
- `__str__` with `None`: the service sets the template list before generating kickstart output.

**Optional one-liner.** On machines under 15 GiB, a kickstart `disp_preload true` is now honored even though the GUI checkbox is disabled ("not enough memory"); upstream forced it off. To keep that rule:

```python
self.choice_disp_preload.set_selected(self.qubes_data.disp_preload and self.qubes_data.disp_preload_available)
```

## 12. `qubes-mgmt-salt-base`: PASS (LOW)

Real `salt-call` (`logs/salt-base-real-salt.log`):

- **Upstream:** `qubes.merge` fails with `AttributeError: module 'collections' has no attribute 'Mapping'`, and `get_fnargs` fails with `AttributeError: module 'salt.utils' has no attribute 'arg_lookup'`.
- **Lane:** both work.

Reach is limited: `qubes.merge` is only user-callable, and `update`/`get_fnargs` have no callers in any repo.

**Salt compatibility:** `salt.utils.args.arg_lookup(...)['kwargs']` exists in both 3006.10 and 3007.15, and `salt.utils.arg_lookup` exists in neither.

## 13. `qubes-tpm-extra`: PASS (LOW)

**Build:** `-Wall -Wextra -Werror` builds and links against the real `-ltspi`. ASan/UBSan are clean with a mock TSPI (`logs/tpm-extra-edge.log`).

**Behavior:**

| Input | Upstream | Lane |
|---|---|---|
| PCR `abc` | extends PCR 0 | rejected |
| PCR `-1` | extends PCR 4294967295 | rejected |
| Bad hex digest | bytes silently zeroed | rejected |
| Valid digest (lower or upper case) | extended | extended, unchanged |

**Only caller:** AEM TPM1 runs `tpm_pcr_extend 13 "$(sha1sum … | cut -d' ' -f1)"`, which is unaffected.

---

## Live lab / dom0

I made one strictly read-only query through `scripts/dom0-exec-locked.sh`: release, package versions, and only the *scheme prefix* of the dom0 user's shadow field.

- It **collided on the shared `hvc1` console** with another session's command (a cleanup of `/var/tmp/udp11335-EfOXxR-rrb6`) that was written concurrently.
- Bash received a garbled line and rejected it with a syntax error, so **neither command ran**. Nothing was modified by this review.
- **That other session's cleanup did not execute**, so its staging directory is probably still in dom0.
- I did not retry, to avoid disrupting other sessions. **dom0 package freshness (latest + security-testing) was not verified by this review.**

## Problems with the lane's evidence (for the record)

- **Test doubles that don't match production:**
  - `/bin/sh` used where the real service runs `/bin/bash` (`qubes-ansible`, `qubes-mgmt-salt`).
  - `/bin/sh -c` used where real Salt runs `python_shell=False` (`dom0-qvm`).
  - Jinja + PyYAML with a stubbed `cmd.run` instead of the Salt loader (sys-gui).
  - Mocked `enabled()`/`prepare_paths()` (topd).
  - A static YAML check instead of a Salt run (base-config).
- **Composition** with the tracker patch was only dry-run (`git apply --check`), and the lane test is not stack-compatible.
- **Factual errors:**
  - "31/31" unit tests (the file has 26).
  - Salt line numbers.
  - `kbdinteractiveauthentication yes` on F41.
  - "`!` → `None`" (it is `''`).
  - "123456 on `sys-gui-vnc`".

## How to reproduce

- **Container image:** `localhost/verify-opus-s5a:fc41-salt`, built from `img/Containerfile` (lane-s5a-qa:fc41 + Fedora `salt`/`salt-minion` 3007.5 + `python3-libdnf5` + `diffutils`).
- **Qubes Salt 3007.15 trees:** `salt-src/up/salt-3007.15` (upstream qubes-salt patch series) and `salt-src/pa/salt-3007.15` (lane series). The tarball is checked against `salt-3007.15.tar.gz.sha512`.
- **Working trees:** `wt/` holds pristine clones. `wt-pa-*` = lane applied, `wt-fx-*` = lane + fix, `wt-st*-ms` = tracker + lane (+ fix).
- **Scripts:** all executable checks are in `tests/`, with outputs in `logs/`. Each section above names its script and log.
