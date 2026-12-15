# JQ23-I3: qubes-anaconda-addon USB keyboard checkbox

- Issue: https://github.com/QubesOS/qubes-issues/issues/11408 (Bug report template, P: default, type Bug) [sec:mid]
- PR: https://github.com/QubesOS/qubes-anaconda-addon/pull/30, signed commit 10761f1d38a72fb4e28b0c4fc748de4ecdbb5215 on d19b7de; code-signing success; GitLab CI pending at submit
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md

## Checks
- main still d19b7de; no duplicate (closest: qubes-issues#10337, no-VT-d hardware, closed not applicable; #10156 kickstart path, different).
- Open PRs #27/#28/#29 merge cleanly with the fix (git merge-tree).
- Kit pytest harness: 3 failed/4 passed on d19b7de, 7 passed with fix. pylint 66 identical messages before/after; black no change on new lines.
- Committed spoke sha256 b47816b7... equals the file in the tested RPM.

## Priority judgement: sec:mid
Attacker: malicious USB device / compromised sys-usb injecting keystrokes into dom0. Affected: graphical installs where a USB keyboard-class device is detected and the user unticks the box (opt-out, not default). Demonstrated live: dom0 qrexec decision "allowed to dom0" against the user's choice, plus usbcore.authorized_default=0 instead of hide_all_usb. Not high: needs the user to deviate from the default, and the default itself is a documented trade-off.

## Clarity judgement (applied)
Lead with what breaks; policy line + qrexec line visible in Expected/Actual; one screenshot (unticked box with detected keyboard list) in the issue only, since the stock and patched screens are byte-identical (bug is in what apply() saves); PR carries the 3-row table above the fold and three folds (before/after/regression) with each excerpt labelled with its source log, since lines come from several logs. LUKS screenshots left behind the link. Dropped the #7674 YubiKey citation from the J3 notes (that issue doesn't mention YubiKeys).

## EXP-U9 notes for i-3
1. Text-mode initial setup has no keyboard option: stated in the issue; fix does not touch it.
2. Pillar qvm.usb-keyboard stays enabled after firstboot: confirmed in the stock run's offline read (logs/30 lists qvm.usb-keyboard.top; patched-unticked logs/31 does not). Mentioned in the issue; re-run effect is source reading only. With the fix the pillar is only enabled when the user keeps the box ticked, so it matches the choice.
