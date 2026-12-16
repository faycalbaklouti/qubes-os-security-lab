Form of the text (an edit of our own open issue on QubesOS/qubes-issues, filed with the Bug report (Markdown template); kind sec, priority low (title tag [sec:low] stays)):
- Exactly these six headings, in this order, and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information.
- Expected and Actual are one line each (Actual may add the decisive lines in a code block).
- Additional information points (workaround, cause permalink, fix PR, proof link, related items); it doesn't narrate. One <details><summary>...</summary> fold at its end with the decisive observed lines given below, verbatim. Full logs stay on the proof page.
- The last line of the body is exactly: Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran them by hand.
- No model names in the body. No @mentions. Don't call anything by internal names (no lab or host names).
- This is a security issue: the Brief summary opens with the four grounds below, before any code name.
- Our fix PR QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 is open and carries the explanation, so the issue stays short and points to it.

Security grounds (all four, from evidence):
- Attacker: someone who controls sys-gui (a compromised GUI domain).
- Boundary: sys-gui keeps global write access to the dom0 Admin API (it can create qubes and set global properties) after the user lowered its global permissions to read-only in pillar and applied the state again; Salt reports success.
- Precondition (uncommon): the user opted into sys-gui and lowered its permission after the first setup (or removed the key to get the limited sys-gui that QubesOS/qubes-issues#11323 describes).
- Shown, with the stock package qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41 on Qubes OS 4.3.2: after the change to ro, sys-gui created a qube with admin.vm.Create.AppVM.

Facts:
- Cause: the state appends the policy lines for the current value of admin-global-permissions, but never removes the lines of the other value, so the rwx lines from the first setup stay in /etc/qubes/policy.d/include/admin-global-rwx.
- Steps:
  1. Set up sys-gui as in the GUI domain documentation (https://doc.qubes-os.org/en/latest/user/advanced-topics/gui-domain.html), with the shipped pillar (admin-global-permissions: 'rwx'). The dom0 part is enough: sudo qubesctl top.enable qvm.sys-gui; sudo qubesctl top.enable qvm.sys-gui pillar=True; sudo qubesctl --dom0-only state.highstate; sudo qubesctl top.disable qvm.sys-gui
  2. Change the value to 'ro' in /srv/pillar/base/qvm/sys-gui.sls and apply again: sudo qubesctl top.enable qvm.sys-gui; sudo qubesctl --dom0-only state.highstate
  3. qvm-start sys-gui; echo -n 'name=test label=red' | qvm-run -p sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce'
- Expected: dom0 refuses the call (`Request refused`), as it does when pillar has ro before the first setup.
- Actual (observed): Salt reports success, the call creates the qube test, and admin-global-rwx still has the three sys-gui lines.
- Workaround: delete the three sys-gui lines from /etc/qubes/policy.d/include/admin-global-rwx by hand. After removing admin-global-permissions from pillar, also delete any sys-gui lines from admin-global-ro.
- Also: a build of main behaves the same (observed).
- Affected releases: R4.3 (qubes-mgmt-salt-dom0-virtual-machines 4.3.19-1), and main.
- Fix: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 (open): the state also removes the lines of the other value.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md
- Decisive lines for the fold (verbatim, stock 4.3.19-1, after the change to ro and the second highstate):
```
$ grep '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx
sys-gui @adminvm allow target=dom0
sys-gui @tag:guivm-sys-gui allow target=dom0
sys-gui sys-gui allow target=dom0
$ echo -n 'name=test label=red' | qvm-run -p sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' | tr '\0' ' '; rc=${PIPESTATUS[1]}; echo; echo "exit code: $rc"
0 
exit code: 0
$ qvm-ls --no-spinner --fields NAME,CLASS,LABEL test
NAME  CLASS  LABEL
test  AppVM  red
```
