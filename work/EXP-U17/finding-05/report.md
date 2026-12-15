# EXP-U17-05: `AssumeYesForAskResolution` fails on `@dispvm`, `@default`, `@adminvm`, `uuid:*`, and `ask target=*` rules

`AssumeYesForAskResolution.execute()` in `qrexec/tools/qrexec_policy_exec.py` (`lines 54-58`) passes raw `self.request.target` to `self.handle_user_response(True, ...)`. Because `self.targets_for_ask` contains only expanded concrete target names (`@dispvm:<dvm>`, `dom0`, `<vmname>`), `--assume-yes-for-ask` (as well as `assume_yes_for_ask=yes` on `policy.sock`, `policy.EvalSimple`, and `policy.EvalGUI`) falsely denies valid `ask` rules whenever the request target is `@dispvm`, `@default` (with `default_target=`), `@adminvm`, `uuid:<uuid>`, `@dispvm:uuid:<uuid>`, or redirected via `ask target=<vm>`.

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-core-qrexec` (`main` `af105736920a03d5ad1baa4c0406c67578404d20`) |
| Shipped R4.3.2 package | `qubes-core-qrexec-4.3.15-1.fc41.x86_64` (`qrexec/tools/qrexec_policy_exec.py:54-58`) |
| Boundary crossed | None (fails closed to `result=deny`; functional bug) |
| Configuration | Default (reproduced read-only on live R4.3.2 `aws3-lab-dom0` against shipped `/etc/qubes/policy.d/80-whonix.policy`) |
| Severity / proposed tag | **LOW** (`[bug:low]`) |
| Upstream disposition | `tracker-only` (code analysis functional bug with no matching open user report, per `qubes-devel` steer) |
| Evidence | `poc/live-dom0-readonly.txt`, `poc/test_finding_05.py`, `poc/before.txt`, `poc/after.txt`, `patch/0001-policy-exec-resolve-special-and-redirected-targets-i.patch` |

## Live Read-Only Observation (`aws3-lab-dom0`) & Fix

On stock R4.3.2 `aws3-lab-dom0` (`poc/live-dom0-readonly.txt`), shipped `/etc/qubes/policy.d/80-whonix.policy` has:
`qubes.OpenInVM * @tag:anon-vm @dispvm ask default_target=@dispvm` followed by `@anyvm deny`.
Running `qrexec-policy-exec --assume-yes-for-ask --just-evaluate anon-whonix @dispvm qubes.OpenInVM+` fails with `denied: target @dispvm is not a valid choice` (exit `1`), while passing `@dispvm:whonix-workstation-18-dvm` directly hits line 38 `@anyvm deny` (exit `1`).

`patch/0001-policy-exec-resolve-special-and-redirected-targets-i.patch` normalizes explicit `ask target=` redirects, `@default` (to `self.default_target`), `DispVM` (`@dispvm`), `is_dom0`, and `uuid:`/`@dispvm:uuid:` targets before calling `handle_user_response()`, without ever redirecting a caller's explicit non-`@default` target to `default_target`.

- Pre-fix (`poc/before.txt` & `poc/live-dom0-readonly.txt`): FAILS (`result=deny`).
- Post-fix (`poc/after.txt`): `test_finding_05.py` PASSES (`2 passed in 0.03s`), all 214 upstream `qrexec` policy/tool tests + 42 subtests PASS, `git apply --check --whitespace=error` exit `0`.
