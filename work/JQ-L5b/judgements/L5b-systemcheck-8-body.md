# L5b-systemcheck-8-body: done

Target: https://github.com/Kicksecure/systemcheck/pull/8 (in-place body edit, posted 2026-12-13T02:31Z with add_traces.py through `JQ-L5b/apply.py`).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65e4dde080708dd0739ec8894666bc8d495ad0bd/proofs/Kicksecure__systemcheck__8/README.md

## Gates
1. PR open, not draft, head `e56b3410f0cb18e8d396b345b0ae0e05a5fc3128` = the head the proof built (signed force-push 12 Dec 10:16Z). 0 comments, reviews or threads; nothing quoted or answered.
2. Proof: `.deb` builds of base 53be64f2 and head e56b3410 in a whonix-workstation-18 clone. Default user-sysmaint-split: `user` can't execute sudo on either build (exit 126). With /usr/bin/sudo set to 4755: on base sudo runs journalctl x2 (rc=0), apparmor-info (rc=1 from the tool, audit output printed) and anondate (rc=4 from the tool) as root without a password; on head all four are refused ("a password is required"); whonix-firewall status (kept rule) works on both. Regression: systemcheck --cli on head ran on a workstation and a gateway qube (both templates got the head sudoers file, hash 4bf3ef85, per the lane's supplements.log) with no sudo prompt. Passes with the corrections below.
3. Clarity: corrected overclaims and stated the scope a maintainer needs.

## What changed against the live body and the lane draft
- Live body said "four" rules; the diff removes five (two journalctl rules). Body now lists all five.
- Lane draft and proof README said all five commands were "allowed (rc=0)" on base. The base log shows rc=0 only for the two journalctl rules; apparmor-info and anondate ran as root but exited 1 and 4 on their own; `dmesg ""` was refused on base too, because the test passed an empty-string argument that the no-argument rule doesn't match. The visible key lines now show base and head per command, and one paragraph explains the dmesg case (the rule's removal is still shown by sudo -l).
- Added the default-install scope: with user-sysmaint-split (sudo 4750 root:sysmaint) these rules have no effect, which a maintainer needs to rate the change. Dropped the draft's unverified "matching Unrestricted Admin installs"; the body says what was done (sudo temporarily 4755).
- Pointed to usr/lib/privleap/conf.d/systemcheck.conf, where systemcheck now runs anondate, journalctl --dmesg and apparmor-info (checked at head: no remaining sudo calls for the removed commands).
- Regression stated as observed: systemcheck --cli ran to the end without sudo prompts but exited 1 on both qubes (degraded test qubes: failed units; helper-scripts force-installed without uuid-runtime), and there is no base systemcheck --cli run.
- Removed the stale "Debian trixie container" sentence and the duplicate "Fixes #7".
- Folds: before, after, regression; the visudo/diff fold dropped (visudo result is one sentence; the diff is the PR diff). ANSI color codes stripped and lab qube names mapped to test-* names in the folded traces.

## Rendered check
Live body identical to the dump (38157 chars, under 65,000), OPEN, head unchanged, <details> 3/3, fence lines 8, disclosure last. GitHub render: 3 <details>, 4 <pre>, no stray fence. Logged with log_action.sh.
