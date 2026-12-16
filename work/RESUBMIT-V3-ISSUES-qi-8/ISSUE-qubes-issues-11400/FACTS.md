Issue: QubesOS/qubes-issues#11400, open, tag [bug:mid] (kept, title kept). Labels C: core, P: default, pr submitted, affects-4.4. Bug report template. Our PR QubesOS/qubes-core-admin#1019 (open) carries the fix and its explanation, so the issue stays short and points to it.
Thread context (do not repeat, do not answer): marmarek, 12 Dec: "I recently hit this on https://github.com/QubesOS/qvm-create-windows-qube/commit/ce2aa58c1d22a3e9946da6356cdf51160f01f610". Nobody quoted the issue body.

Qubes OS release: R4.4 development, qubes-core-dom0 built from core-admin main (tested d6f47cb4; main fb2b66d8 still has the cause). R4.3 (qubes-core-dom0 4.3.53) is not affected.
What the user sees: deleting the last firewall rule of a qube fails with `ProtocolError: expected payload` and the rule list stays at `action=accept`; `qvm-notes --delete` fails the same way and the notes stay. A clone or a restored backup of a qube with an empty rule list gets the default `action=accept` rule (qvm-clone exits 1 but creates the clone; qvm-backup-restore prints "Failed to set firewall" and "Failed to set notes" and exits 0).
Cause: qubesd rejects an empty payload for admin.vm.firewall.Set and admin.vm.notes.Set, which are declared with wants_payload=True; an empty payload is how the client asks for an empty rule list and for empty notes. Permalink: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/admin.py#L2351-L2357
Steps to reproduce (dom0, any throwaway qube, here test-vm):
qvm-firewall test-vm reset
qvm-firewall test-vm del --rule-no 0
qvm-notes --set hello test-vm
qvm-notes --force --delete test-vm
Expected: as on R4.3: an empty rule list and cleared notes.
Actual (observation, main d6f47cb4 RPM):
$ qvm-firewall test-vm del --rule-no 0
Traceback (most recent call last):
  ...
qubesadmin.exc.ProtocolError: expected payload
$ qvm-firewall --raw test-vm list
action=accept
qvm-notes --force --delete ends with the same ProtocolError, and qvm-notes --print still shows hello.
Limitation: the accept rule after clone and restore was read from the rule list; network traffic was not tested (the test qube had no net qube).
Fix: QubesOS/qubes-core-admin#1019.
Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md (Result table: 4.3.53, main d6f47cb4, main + fix; trace-before.txt has the full output).
Disclosure sentence facts: the AI found and reproduced the bug in dom0 with a qubes-core-dom0 package built from main and wrote this text; a maintainer hit the same bug independently (comment below); a person did not re-run the steps by hand.

Decisions after council round 1 (follow these):
- Title unchanged. Steps start in dom0 with a throwaway qube.
- Summary: lead with the failed deletion and the notes that can't be cleared. Then: "Cloning or restoring a qube with an empty rule list gives the new qube the default `action=accept` rule."
- Qubes OS release: R4.4 development, qubes-core-dom0 built from core-admin main at d6f47cb4. R4.3 (qubes-core-dom0 4.3.53) is not affected.
- Additional information: cause permalink, fix #1019, limitation (rule lists only, traffic not tested), one plain fold, proof link, each link once.
- The fold (title: Clone and restore of a qube with an empty rule list, main d6f47cb4), exactly these lines:
$ qvm-firewall --raw src list
$ qvm-clone src new
...
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-check new
qvm-check: new: exists
$ qvm-firewall --raw new list
action=accept

$ echo y | qvm-backup-restore -p PASSFILE --rename-conflicting BACKUP   # 4.3 backup of src
src-1: Failed to set firewall
...
qubesadmin.exc.ProtocolError: expected payload
src-1: Failed to set notes
...
qubesadmin.exc.ProtocolError: expected payload
[exit 0]
$ qvm-firewall --raw src-1 list
action=accept
  One sentence before it: qube names and paths are shortened and tracebacks cut; the rule list of the restored qube was read afterwards, after dom0 was back on 4.3.53 (proof page, restore-check.txt).
- End with the disclosure sentence.
