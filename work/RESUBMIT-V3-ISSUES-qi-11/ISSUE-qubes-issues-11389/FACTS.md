# Facts: QubesOS/qubes-issues#11389 (in-place edit of our open issue)

Kind and priority: bug:low. Template: Minor bug report, the six headings exactly.
Title (new): qubesctl fails to render the sys-gui pillar when the dom0 user's password is locked [bug:low]
Qubes OS release line: R4.3 (qubes-mgmt-salt-dom0-virtual-machines 4.3.19-1)

- Scope: ONLY the render failure. Do not describe the `123456` default, how it should change, or what reaches the interface qube; that stays in the PR.
- What the user sees: with the `qvm.sys-gui-vnc` pillar top enabled, Salt in dom0 fails to render the pillar when the first member of the `qubes` group has a locked password field such as `!!`. The `sys-gui-gpu` pillar has the same lines.
- Who hits it: someone setting up an interface qube (sys-gui-vnc or sys-gui-gpu) with these formulas while that dom0 user's password field is locked. An ordinary password hash renders fine.
- Steps (run as root in dom0, run as written on 14 Dec on Qubes OS 4.3.2 with stock 4.3.19-1; step 3 binds a test file over /etc/shadow in a private mount namespace, so Salt never reads the real file and no account changes):
  1. `qubesctl top.enable qvm.sys-gui-vnc pillar=true` (if `/srv/pillar/_tops/base/` already lists `qvm.sys-gui-vnc.top`, skip this and the `top.disable` in step 4)
  2. Write a test file with a locked password for the first member of the qubes group:
     u=$(getent group qubes | cut -d: -f4 | cut -d, -f1)
     printf 'root:*:20000:0:99999:7:::\n%s:!!:20000:0:99999:7:::\n' "$u" > /run/shadow-test
     chmod 600 /run/shadow-test
  3. unshare -m bash -c 'mount --bind /run/shadow-test /etc/shadow && qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash'
  4. rm -f /run/shadow-test ; qubesctl top.disable qvm.sys-gui-vnc pillar=true
- Expected: `pillar.get` prints the field from the test file, `!!`.
- Actual (observed): the pillar fails to render: `salt.exceptions.SaltRenderError: did not find expected tag URI` and `[CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed. Please see master log for details.`
- Cause: the pillar file writes the hash into YAML without quotes, and YAML reads the unquoted `!!` as a tag: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/pillar/qvm/sys-gui-vnc.sls#L8-L21
- Also seen on a bare-metal Qubes OS 4.3.2 dom0 (on the proof page): a `!$6$...` or `*` field fails to render the same way.
- Fix: our open PR QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 quotes the hash. It also changes what an empty field gives, and explains that there. The PR carries the explanation; the issue stays short and points to it.
- Workaround: none tested.
- Proof page: PROOF_URL
- The one fold, verbatim lines from the run (keep exactly):
  $ unshare -m bash -c 'mount --bind /run/shadow-test /etc/shadow && qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash'
  [CRITICAL] Rendering SLS 'qvm.sys-gui-vnc' failed, render error:
  did not find expected tag URI
  salt.exceptions.SaltRenderError: did not find expected tag URI
  [CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed. Please see master log for details.
- No security-grounds paragraph (dom0 Salt on dom0's own password field).
- Disclosure sentence (exact, last line): Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.
