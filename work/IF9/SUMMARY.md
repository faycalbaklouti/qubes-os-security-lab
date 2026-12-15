# IF9: dom0 lock screen and suspend/resume

Two user-reported bugs are fixed and proven end to end in a private nested Qubes OS 4.3.2 lab (KSM on at L0), with the proofs published and the PRs queued for the judges. A third report is reproduced and diagnosed and queued as a comment. One report could not be reproduced. Nested S3 suspend/resume works in our labs. Nothing was posted.

## Claimed issues

| Issue | Outcome | Proof | Judge-queue item |
|---|---|---|---|
| QubesOS/qubes-issues#10688 (Ctrl+Alt+L logs out instead of locking) | Fixed: qubes-desktop-linux-xfce4 commit 2649e04 drops the stale `<Control><Alt>L` logout binding and removes it from existing users' lists in update-xfce-config. Stock 4.2.5-1 and a main build open the logout dialog; the fix build locks, for an existing and a new profile. | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41542becd2a6c676109046367a4bb578c69f426d/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/README.md) (tracker 41542be; lane copy proof/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/, log e2e.log) | JUDGE-QUEUE/items/IF9-qubes-desktop-linux-xfce4-10688.json (new-pr; planned-10688-pr-title.txt, planned-10688-pr-body.md, qubes-desktop-linux-xfce4-fix-ctrl-alt-l-lock.bundle) |
| QubesOS/qubes-issues#10465 (notifications through the lock screen with animated savers) | Fixed: qubes-gui-daemon commits 530dcc9 (recognize xfce4-screensaver by default) and 908194b (keep re-mapped popups below the screensaver). A qube's popup was drawn over the lock screen in 19/2841 frames (blank saver) and 150/2473 (animated) on stock 4.3.20-1, 5/2501 and 89/2635 with the first commit alone, 0/3030 and 0/2769 with both. | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dff2dc43ef22e1e41af797f2f3702dfa9b8ccb81/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md) (tracker dff2dc4; lane copy proof/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/, logs e2e.log and logs/first-commit-only-e2e.log) | JUDGE-QUEUE/items/IF9-qubes-gui-daemon-10465.json (new-pr; planned-10465-pr-title.txt, planned-10465-pr-body.md, qubes-gui-daemon-xfce4-screensaver-popups.bundle) |
| QubesOS/qubes-issues#11050 (duplicate lock/sleep between xss-lock and xfce4-screensaver) | Reproduced and diagnosed, no PR (two-fix cap): with "Lock screen with system sleep" off, the stock session is locked after resume, without xss-lock it is not, and xfce4-screensaver locks by itself when the option is on. The comment offers a PR that drops the xss-lock autostart. | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/830852a0ddd6dce2b8d2826255be9680d56315d3/proofs/QubesOS__qubes-issues__11050-xss-lock-sleep/README.md) (tracker 830852a; lane copy proof/QubesOS__qubes-issues__11050-xss-lock-sleep/, log suspend-tests.log) | JUDGE-QUEUE/items/IF9-qubes-issues-11050-diagnosis.json (comment; planned-11050-comment.md) |
| QubesOS/qubes-issues#8225 (screen contents shown while the screensaver is active) | Not reproduced: mode switches and output off/on with xrandr while locked gave 3432 frames with only the mouse pointer on black (raw/t8225/run.log, raw/t8225/locked-xrandr-summary.txt, raw/t8225/hit-01806-zoom.png). The reports need multi-monitor or HDMI/DP-switch hotplug, which the lab can't provide. | raw/t8225/ | none: no reproduction, and a "could not reproduce in a VM" comment wouldn't help the maintainers |

The other candidates from the brief (#10170, #10509, #10677, #10679) and the rest of the label lists are in triage.md with the reason for each: they need USB passthrough to sys-usb, S0ix or other real hardware, or a defaults decision by the maintainers.

## Nested S3

Xen 4.19.6 under QEMU 8.2.2/KVM suspends to S3 from dom0 (`systemctl suspend`) and wakes on QMP `system_wakeup`; the Qubes suspend hooks run and sys-net (HVM) and sys-firewall (PVH) come back. Five suspend/resume cycles ran without a problem. Trace: proof/QubesOS__qubes-issues__11050-xss-lock-sleep/s3/first-nested-s3-trial.log. The q35 machine advertises S3 by default; the private boot script (raw/boot-lab-if9.sh) only makes `ICH9-LPC.disable_s3=0` explicit, so the stock boot-lab.sh should work the same.

## Branches and builds

All commits have author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and are unsigned, for the judge to sign with C639016166787AC6:

- qubes-desktop-linux-xfce4: 2649e04ee12abc5b6e900b071a2d2dffec6f7583 on main ca3b66e (cherry-picks onto release4.3 only after df3423e).
- qubes-gui-daemon: 530dcc900313759854c8a54aab321c55e1334066 and 908194bcd7a320175adf722707dcd762c34ec148 on main 4d8c2519ec70; both cherry-pick cleanly onto release4.3 (tested as 5f7e121 and 726c8f8 on v4.3.20). They conflict textually with QubesOS/qubes-gui-daemon#194 (same default-list lines).

RPMs were built from `git archive` and each repo's spec.in with rpmbuild in Fedora 41 containers (Qubes R4.3 repo for build dependencies), not with qubes-builderv2; the "before" packages are the signed official RPMs, header digests matched to the installed ones.

## Evidence in this directory

proof/ (three published proof folders), raw/ (#8225 run, exploratory #10465 runs with the invalid manual qubes-guid restart marked in raw/t10465-exploratory/guid-manual-restart/README.txt, earlier attempts, lab boot and setup logs), triage.md, planned-*.md, *.bundle.

## Models

Every step of this lane ran on anthropic/claude-opus-5-5 (PI_MODEL in the session environment). No step was declined, so no fallback model was used.

## Lab

The private lab if9 on aws4 was stopped and deleted (/srv/e2e/if9), and so was the aws4 work area; the other labs on aws4 were not touched.

## Still open

- The judges sign, push and post the three queued items. Before posting user-report PRs, check the status room for marmarek's answer on continuing that work.
- Not tested: real hardware or a real GPU and multi-monitor setups; systems that still use xscreensaver; the qubes-gui-daemon main (R4.4) build at runtime (compile-checked only); Xfce in VM templates for the xfce4-settings-qubes change; sys-gui.
- #11050 needs a maintainer decision before a PR; #10170 could be tried later with USB controller passthrough to sys-usb now that nested S3 works.
