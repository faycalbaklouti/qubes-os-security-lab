# Plan: body of QubesOS/qubes-issues#11406

Author: anthropic/claude-fable-5-2. Title, unchanged: "installer: default boot entry runs /ks.cfg and unsigned driver updates from any OEMDRV-labelled volume [sec:mid]".
State: open; labels C: installer, security, P: default, diagnosed, pr submitted, affects-4.3. marmarek first read it as the visible `QUBES_OEM` entry ("very much intentional", https://github.com/QubesOS/qubes-issues/issues/11406#issuecomment-7657931537) and the bot closed it. Two minutes later: "Hm, wait, you meant OEMDRV (which isn't visible in the boot menu), not QUBES_OEM. Ok, we can disable OEMDRV as an extra hardening (but if your system was compromised before, malware could still hide in firmware, and qubes installer can do nothing about it)." (https://github.com/QubesOS/qubes-issues/issues/11406#issuecomment-7657964567). The later comments discuss firmware persistence, not the finding. Our PR QubesOS/qubes-anaconda#43 is open.

## Problem
Three things in the posted body are not exact, and one misled a maintainer:
1. The lead didn't say early that this is Anaconda's own OEMDRV lookup, so it was taken for the `QUBES_OEM` entry.
2. It says a kickstart reaches "the installed dom0" through `%post`. No full install was run; only `%pre` and the driver-update RPM ran, in the installer.
3. It says "default" entry. grub.cfg on the ISO has `set default="1"`, so the menu default is "Test media and install Qubes OS R4.3.2". The run passed the kernel arguments of the first entry, "Install Qubes OS R4.3.2", to the kernel from QEMU, without `quiet` and with a serial console.
Also, the markers in the trace carry an internal test label, and the fix is described although the PR does that.

## Facts and where each goes (V visible, F fold, L link only, X dropped)
- V grounds, as the Brief summary:
  - attacker and what they control: a compromised qube that can write to a USB drive or another disk;
  - effect and boundary: its own commands run as root in the Qubes OS installer, outside the qube;
  - precondition and how common: the drive is still attached at the next install or reinstall; the lookup itself is on by default;
  - which mechanism: the automatic OEMDRV lookup of upstream Anaconda, which no boot menu entry shows; not the `QUBES_OEM` entry;
  - shown: in KVM, with the R4.3.2 ISO and a stick prepared by hand, a `%pre` script and an unsigned driver-update RPM ran as root in the installer.
- V steps (3), as run: the `ks.cfg`, the FAT image labelled OEMDRV, booting with the kernel arguments of "Install Qubes OS R4.3.2" without `quiet` and with `console=hvc0`.
- V differences of my run, right under the steps: the arguments went to the kernel from QEMU directly, not through the boot menu; the stick also held an unsigned driver-update RPM, which printed the second marker.
- V expected: the installer ignores the stick and starts the interactive install, as in the control run with the same stick labelled `NOTOEM`.
- V actual: six selected lines of the serial log; the internal label of the two markers is cut and the text says so.
- V the one limitation: the run stopped before the system was installed, so nothing shows an effect on the installed system.
- V workaround: disconnect every drive except the installer; `blkid -L OEMDRV` for internal disks.
- V cause pointer: two dracut hooks of upstream Anaconda; unattended Qubes installs use the `QUBES_OEM` entry.
- V fix: QubesOS/qubes-anaconda#43.
- F selected lines of both serial logs in log order: USB detection, the two markers, the automated-install line; for the control the same stick labelled `NOTOEM` and the interactive question.
- L the test record and the two serial logs (tracker e970615b). The link text names only what is there: the test RPM and the boot script are not in that folder.
- X what the PR keeps working; GRUB details; "Nothing in GRUB or the installer says" (the installer does print that it runs pre-installation scripts).

## What the first, incomplete plan round said (GPT 6.3 Astra and Gemini 4 Neon, 17:32 and 17:37 UTC; copies in plan-round-1-partial/)
Taken over: the steps and the output belong to the same test, and the second marker is traced to the extra RPM on the stick; how the run was booted is stated exactly; "nothing said so" is dropped; the attacker needs write access, and the prepared stick is named as such; one limitation sentence instead of three untested items; the release line carries only the ISO and the package; the link text names what the folder holds.
The two critics disagreed on the fold: GPT 6.3 Astra called a missing fold blocking (D3.7, AGENTS.md 6a), Gemini 4 Neon preferred none because the PR has the folds. I keep one short fold: AGENTS.md 6a is the user's rule for issues that claim a live result, and the control run is the part of Expected that the visible lines don't show.

## Options
A. Grounds as the Brief summary with the OEMDRV and `QUBES_OEM` contrast; steps as run; one limitation; one short fold with both runs.
B. A without the fold.
C. Present it as hardening (`bug`), following marmarek's "extra hardening".

Trade-offs: B is shorter, but then the control run that Expected rests on is only behind a link. C changes the tag, which the brief doesn't allow and which would go below the maintainers' `security` label; his wording is reported to the orchestrator instead.

## Which one the maintainers would prefer: A
- marmarek's two comments: the misreading shows what the lead must say first, and "we can disable OEMDRV" settles that the report stands.
- SECURITY-WRITING.md s.4: effect and limits, no severity words, "can" only for what was shown.
- The `security` label is still on the issue (qubes-description-quality D4.1a: never tag below it without a stated reason).

## Model line
Finding by Claude Fable 5.2, verification by Gemini 4 Carbon, review by Claude Opus 5.5 (record) and this council's critics, text by Claude Fable 5.2.

## Choice
A.

## Decision after round 1 (Claude Opus 5.5, 15 Dec)
Round 1: blocking (GPT 6.3 Astra 6, Gemini 4 Neon 6; Claude Opus 5.5 0). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11406/round-1/RESPONSES.md.
- A, shorter: the observed behaviour first, the attacker as an inference with "could", the test in its own sentence, the OEMDRV versus QUBES_OEM distinction once.
- The boot menu claims rest on efi-grub.cfg from the test record (set default="1" is "Test media and install"; the run used the options of "Install Qubes OS R4.3.2" without quiet). The correction of my plan: the earlier note that the menu default is entry 1 is right, but the body names the entry instead of the default.
- Driver-update packages are unpacked, and the test package's drop-in ran the command; the steps are the kickstart half, and the note says so.
- The code explanation (dracut hooks) is left to the PR; the workaround names external drives only.
