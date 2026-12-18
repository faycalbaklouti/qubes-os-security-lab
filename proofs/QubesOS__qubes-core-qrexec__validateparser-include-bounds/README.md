# qubes-core-qrexec: ValidateParser opens include files outside the policy directory (live test of a patch that was not sent)

A qube can make dom0 open files outside the policy directory if it was given the right to replace policy files through the Policy Admin API. It gets parts of their content back in the error message. A qube with that right can already grant itself full control, as `include/admin-policy-rwx` documents. So this is a low-priority hardening bug, and no security impact was demonstrated under default or common Qubes OS configurations. Neither default R4.3.2 nor `sys-gui`, `sys-gui-gpu` or `sys-gui-vnc` delegates `policy.Replace` or `policy.include.Replace` to a qube.

The behavior was shown live on the shipped 4.3.15 package, and a revised patch rejected the same requests. The patch was not sent upstream. A 13 December 2026 review after the run found two problems in a scratch parser probe, not a live test:

- The patch checks only the include lines in the file that a request replaces. A caller that first writes an include file and then a policy file that includes it still gets the outside file parsed, as on `main`.
- The patch rejects an outside include in any file that a request replaces, by design: such a file is in `self.overrides`. So a policy file that already has one can no longer be saved unchanged through the Policy Admin API, and the review counted that as a regression.

The "rejected" results apply only to the single-request cases tested.

## Result

Stock is the shipped `4.3.15-1.fc41`, and the revised patch is commit `2148ad7`.

| Check | Stock | Revised patch |
|---|---|---|
| 1. Includes of three files outside the policy directory | **Opened all three**; leaked content of two on stderr | Rejected all three before open (`EXIT=1`) |
| 2. Three more includes that reach outside, listed below | **Accepted** the `!include-dir` of the directory under `/tmp` (`EXIT=0`, policy file written); the other two were not run on stock | Rejected all three (`EXIT=1`); the two `!include-dir` requests created no file |
| 3. Valid `!include` of a file under `include/` | Works | `EXIT=0`, and the policy linter gives `LINT_RC=0` on the written file |
| 4. Regression in dom0: four save and read paths while another file holds outside includes (none re-saves that file) | `ALL_OK` (4/4 pass) | `ALL_OK` (4/4 pass), and the outside includes of the delegated qube stay rejected |

Raw logs:

- [`before-stock-4.3.15-1.txt`](before-stock-4.3.15-1.txt) and [`after-patched-4.3.15-1.txt`](after-patched-4.3.15-1.txt): the live runs of the first three rows
- [`regression-dom0-tools-4.3.15-1.txt`](regression-dom0-tools-4.3.15-1.txt): the dom0 regression
- [`unit-pytest-219.txt`](unit-pytest-219.txt), [`unit-pytest-admin.txt`](unit-pytest-admin.txt), [`unit-prefix-fail.txt`](unit-prefix-fail.txt) and [`lint-black-pylint.txt`](lint-black-pylint.txt): unit tests and lint

Details behind the table:

- Row 1: a qube with a custom-delegated `policy.include.Replace` sends `!include` lines for three files. They are `/home/user/u17_dom0_secret.txt`, `/var/lib/qubes/qubes.xml` and `/etc/fstab`. On stock, the strings `DOM0_USER_SECRET_8822` and `ext4` from two of them appeared on stderr.
- Row 2: through `policy.Replace` the same qube sends `!include-dir` of a directory under `/tmp` and `!include-dir .`. Through `policy.include.Replace` it sends an include of a symlink under `include/` that points at the first file of row 1.
- The revised patch answers the requests of rows 1 and 2 with `only paths inside /etc/qubes/policy.d are allowed`. For the two `!include-dir` requests of row 2, the log also confirms with `CONFIRMED_NOT_CREATED` that no file was written. The symlink request logs `EXIT=1` without that check.
- Row 3: the linter is `qubes-policy-lint`.
- A previous draft of the patch (`aa6f9c8`) also rejected the requests of the first two rows and passed the third, but it failed the dom0 regression with `3_FAILED`: it broke all three save paths. The unit tests were not run on it (N/A).

The dom0 regression starts from policy with a pre-existing `!include /tmp/...`, `!include-dir /tmp/...`, `!include-dir custom.d` and a symlinked `.policy` file. It runs four checks:

- `qubes-global-config` `PolicyManager.save_rules`
- `PolicyClientWrapper.policy_replace` for an unrelated file
- `PolicyClientWrapper.policy_replace` for `!include-dir custom.d`
- `policy.GetFiles`

None re-saves the file with outside includes, so the second review finding remains untested.

Unit tests and CI checks ran in a Fedora 41 container:

- The two new tests without the parser change: `test_api_replace_rejects_out_of_bounds_includes` fails, and `test_api_replace_preserves_existing_external_includes` passes ([`unit-prefix-fail.txt`](unit-prefix-fail.txt)).
- The revised commit `2148ad7`: `219 passed` (`12/12` in `admin.py`), `black -l 80 --check` clean, `pylint --rcfile=.pylintrc` `10.00/10`.

## What was tested

- Upstream base (`main`): `af105736920a03d5ad1baa4c0406c67578404d20`.
- Revised patch commit, unsigned: `2148ad7ff66428a5c7e8fe6dd71a64521836cf33`, tree `216dfb255e655c13b7e59957e37b337631c8b53d` ([`fix.patch`](fix.patch)).
- Shipped R4.3.2 packages tested live: `qubes-core-qrexec-4.3.15-1.fc41.x86_64` and `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`.
- sha256 of the stock `parser.py`: `15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e`.
- sha256 of the `parser.py` with the revised patch: `dab1c63dc4cb5400c6e8b39455dfc98cb35a5e0b5bb84a27510eecb11411e371`. The stock file was restored afterwards, with `rpm -V` exit `0`.

`qubes-policy-admin` runs in `dom0` as the desktop user (`user`, group `qubes`), not as `root`. That was verified live.

## Environment

- Qubes OS 4.3.2 nested under KVM (`hostname=dom0`, `boot_id=501e4570-4dcf-4fbd-89b4-dc52cd64d32c`). KSM was on at the outer host. The test measures pass or fail, not a timing or memory figure.
- dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`.
- The delegated qube is an app qube based on `fedora-44-xfce`.

## Not covered

- A rebuilt RPM. `parser.py` was patched in place on `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, with the sha256 values above, instead of rebuilding the C and Python x86_64 RPM.
- The GTK windows of the dom0 policy tools. The regression exercised the real Python APIs (`PolicyManager.save_rules()` and `PolicyClientWrapper.policy_replace()`) as the `dom0` `user` over `PolicyClient` -> `qubes-policy-admin`, without driving the windows over X11.
- The two review findings described above.

Models used: verification by Gemini 4 Neon, patch by Claude Opus 5.5, tests by Claude Opus 5.5 and Gemini 4 Neon, review by Claude Fable 5.2 and Gemini 4 Neon, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
