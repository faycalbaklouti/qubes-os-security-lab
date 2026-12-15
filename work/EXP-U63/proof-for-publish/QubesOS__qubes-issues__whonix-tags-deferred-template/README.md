# Running Whonix qube loses Whonix policy rules on template change: proof

A running Whonix-Workstation qube loses its Whonix policy rules as soon as its template is changed to a non-Whonix one. The qube keeps running Whonix until it shuts down. But the change removes its two Whonix tags at once, so dom0 policy decides its own qrexec requests as if it were not a Whonix qube. This happens on Qubes OS R4.4, where the template of a running qube can be changed. This page holds the logs and screenshots behind that report.

## What was run

Qubes OS 4.4.1 (Rdevel), the development build, updated from the `current-testing` repository on 15 December 2026:

| Package | Version | Source |
|---|---|---|
| `qubes-core-dom0` | 4.4.1-1.99 | qubes-core-admin `main` fb2b66d8 (named in the package changelog) |
| `qubes-core-admin-addon-whonix` | 4.4.0-1.4 | `main` cc2b3689 |
| `qubes-core-admin-addon-kicksecure` | 4.3.2-1.6 | `main` a889f199 |

The installed Python files have the same SHA-256 as the files at those commits ([hash list](logs/03-upstream-hashes.txt)). Xen is 4.22.0 and the dom0 kernel 6.18.66. The system ran in a KVM virtual machine. Memory deduplication (KSM) was on at the KVM host and off in dom0, and no timing or memory figure is claimed here.

## Result

| What was checked | Before the template change | While the change is pending |
|---|---|---|
| Tags of `anon-whonix` | `anon-vm`, `sdwdate-gui-client` | neither |
| `qrexec-client-vm @default qubes.GetDate` in `anon-whonix` | `Request refused` | a timestamp |
| `qvm-open-in-vm personal https://example.org` in `anon-whonix` | refused by `80-whonix.policy:43` | dom0 asks for confirmation (`90-default.policy:53`) |
| `sdwdate-gui.ConnectCheck` from a running Fedora qube moved to `whonix-workstation-18` | refused | `sys-whonix` answers `y` |

dom0 answers `qubes.GetDate` itself only when the clock qube is halted. Otherwise it passes the request on to the clock qube, which is `sys-net` here and was running throughout. During the change the active template is still the Whonix one, and the qube still runs Whonix (`/etc/whonix_version` is 18). After it shuts down, it starts on Fedora and the tags match again. dom0 also shows a "Denied: sdwdate-gui.ConnectCheck" notification about once a second while the change is pending, because `sdwdate-gui` in the qube loses its access to `sys-whonix`.

The prompt in the issue's step 7, on the whole dom0 screen with the notifications on the right (an earlier run of the same steps, where no notification covers the dialog):

![dom0 asks whether to allow qubes.OpenURL from anon-whonix](screenshots/02-whonix-qube-openurl-prompt-issue-steps.png)

The same prompt in the final run of the steps, whose output the issue shows, is in [this screenshot](screenshots/03-whonix-qube-openurl-prompt-final-run.png). The first run's prompt is in [this one](screenshots/01-whonix-qube-openurl-prompt-first-run.png).

## Logs

- The issue's steps, run as written: [steps 1 to 7](logs/86-issue-steps-1-to-7.log), then [the Cancel, step 8 and the policy daemon lines](logs/87-issue-steps-7-cancel-and-8.log). The Cancel was a mouse click on the prompt at 06:08:35 UTC ([record](logs/88-cancel-click.log)), the same second as the "denied by the user" line.
- Whonix Workstation to Fedora: [before and after the change](logs/10-f01-A-part1.py.log), then [the prompt, shutdown, restart on Fedora and restore](logs/11-f01-A-part2.py.log). Its policy lines also show the requests to open files and apps in `personal` moving from deny to ask.
- Fedora to Whonix Workstation, then back while running: [log](logs/12-f01-B.py.log).
- The Kicksecure add-on, both directions, with a Debian template marked `kicksecure=1`: [log](logs/13-f01-K.py.log).
- Versions, the update and the policy files: [versions](logs/00-versions.sh.log), [update](logs/01-update.sh.log), [policy lines](logs/02-policy.sh.log).

## Test of one possible fix (not a submitted patch)

A test-only guard in both installed add-ons skipped `property-set:template` while the qube is not halted ([diff and qubesd restart](logs/20-f01-fix-apply.py.log)). The same checks ran unmodified, with the guard, and after the original files were restored with `rpm -V` clean ([restore](logs/22-f01-fix-revert.py.log)):

| Check | Unmodified ([log](logs/21-f01-arm-stock.py.log)) | Guard ([log](logs/23-f01-arm-fixed.py.log)) | Restored ([log](logs/25-f01-arm-reverted.py.log)) |
|---|---|---|---|
| `anon-whonix` tags while the change is pending | none | both | none |
| `qubes.GetDate` from `anon-whonix` | answered | refused | answered |
| `work` tags while its change to Whonix is pending | both | none | both |

With the guard, tags still followed a template change on a halted qube, the update at shutdown, a new Whonix qube and a qubesd restart, the same as unmodified. The guard is one of two possible owners for a fix. The issue asks the maintainer which one.

## Not covered

- R4.3 was not run. Its code refuses a template change on a running qube.
- No Kicksecure template was installed. The Debian template with the `kicksecure` feature stands in for one.
- Named disposables, a change to a Whonix Gateway template, and a management qube making the change were not tested.
- No prompt was accepted, and no Tor bypass or IP address leak was shown.

Models used: finding by Claude Fable 5.2 and Gemini 4 Carbon, verification by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
