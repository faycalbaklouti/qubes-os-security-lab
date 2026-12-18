#!/usr/bin/env python3
import os
import sys

ROOT = "/srv/lanes/DOCS-PROOFS-08-A2/tracker"
FILES = [l.strip() for l in open("/srv/lanes/DOCS-PROOFS-08-A2/FILES.txt") if l.strip()]

R = [
    ("With each patch, the repository's full `./run-tests` passed, the new tests included:",
     "The full `./run-tests` suite passed, including the new tests:"),
    ("The bad name only reaches the script when a policy rule allows such an argument, and the shipped policy allows only specific ones.",
     "The name reaches the script only if policy allows that argument. The shipped policy allows only specific arguments."),
    ("As of 18 December 2026 the issue is closed. It was closed as completed on 16 December 2026, after",
     "Status on 18 December 2026: closed as completed on 16 December 2026, after"),
    ("The first lines of the log:", "The log starts:"),
    ("Both patch versions change two more checks.", "Both versions change two more checks."),
    ("The bare-metal run of the PR (hand-ported to 4.3.36) is part 6 of the run report in",
     "The bare-metal run of the PR (hand-ported to 4.3.36) is section 6 of the run report in"),
    ("The run of the issue's steps shows how the base handles such a backup.",
     "Running the issue's steps showed how the base handles such a backup."),
    ("The bare-metal dom0 run with full-screen screenshots is part 1 of the run report in",
     "The bare-metal dom0 run with full-screen screenshots is section 1 of the run report in"),
    ("The repository file of the official template:", "The official template's repository file:"),
    ("Rerunning the sign stage signs the file again. ", ""),
    ("Rejected means that the target fails with make exit code 2, which stops the build.",
     "Rejected means the target fails with make exit code 2 and stops the build."),
    ("Installed means that the mocked copy step of dom0 wrote the script into the harness.",
     "Installed means the mock dom0 copy step wrote the script into the harness."),
    ("The policy case ran with both policy layouts, the current one and the R4.0 file, with the same results.",
     "The policy case gave the same results with the current layout and the R4.0 file."),
    ("The upgrade tool already handles the same situation: on a system without volume groups, stage 5 of `qubes-dist-upgrade` runs",
     "On a system without volume groups, stage 5 of `qubes-dist-upgrade` runs"),
    ("Both runs gave the same result. ", ""),
    ("After each step the script ran `qvm-firewall work-test list`. After OK it also ran `qvm-firewall --raw work-test list`. In the net qube it ran `nft list table ip qubes-firewall`.",
     "After OK the script also ran `qvm-firewall --raw work-test list`."),
    ("\n\nThe cropped window screenshots of run 1 are not used, because the full-screen captures show the same states.", ""),
    ("This folder is the end-to-end record for the fix in commit", "This folder records the end-to-end test of commit"),
    ("The window can enable the option but can't disable it.", "The window can only enable it."),
    ("The official package was run again after the test builds, with the same results as the first time",
     "The official package gave the same results before and after the test builds"),
    ("On 16 December it was revised (tree `56868d63`). The revision quotes the hash and keeps the upstream result for an empty field.",
     "The 16 December revision (tree `56868d63`) quotes the hash and keeps the upstream result for an empty field."),
    ("It was found by reading the code, and no user has reported it, so it stays in this tracker as `[bug:low]` and was not sent upstream.",
     "Code inspection found it. No user has reported it, so it stays in this tracker as `[bug:low]` and was not sent upstream."),
    ("It affects only systems with zero or several users in the `qubes` group, and no security impact is claimed.",
     "No security impact is claimed."),
    ("This policy consistency change was not sent upstream, and it stays in the tracker for three reasons:",
     "This policy consistency change stays in the tracker and was not sent upstream, for three reasons:"),
    ("That is what this change does, as a policy choice rather than a fix.", "This change narrows the policy by choice, not as a fix."),
    ("The change also has a cost. While `45-sys-gui-gpu.policy` exists,",
     "The change also removes the dom0 answer, which has a use. While `45-sys-gui-gpu.policy` exists,"),
    ("A physical GPU was not passed through to `sys-gui-gpu`, which requires bare-metal GPU passthrough. So no prompt was shown, and no input event was sent.",
     "`sys-gui-gpu` requires bare-metal GPU passthrough. Without it, no prompt was shown and no input event was sent."),
    ("| KSM | off in dom0 (`/sys/kernel/mm/ksm/run` = 0; Xen page sharing 0). Nothing here depends on timing or memory. |",
     "| KSM | off in dom0 (`/sys/kernel/mm/ksm/run` = 0; Xen page sharing 0). It doesn't matter here: the test checks when a rule expires, not timing performance or memory. |"),
    ("All PNGs and several video frames were checked by eye.", "An AI agent inspected all PNGs and several video frames visually."),
    ("the rendered policy offers two answers: sys-gui-gpu and dom0.", "the rendered policy gives the prompt two targets, sys-gui-gpu and dom0."),
    ("This was evaluated in dom0 of Qubes OS 4.3.2 on 13 December 2026, without passing a GPU through to sys-gui-gpu.",
     "This was evaluated in dom0 of Qubes OS 4.3.2 on 13 December 2026, without passing a GPU through to sys-gui-gpu, so no prompt was shown."),
    ("It creates an empty `/etc/lvm/devices/system.devices` at install time if the file is missing. It was not built or tested here.",
     "If `/etc/lvm/devices/system.devices` is missing at install time, it runs `lvmdevices --refresh --update`, the command that made the devices file of case 4. The pull request was not built or tested here."),
    ("By its name, that test checks that a frontend shutdown clears the attached-webcam cache, which neither issue describes.",
     "The source of the tests is not published. By its name, that test checks that a frontend shutdown clears the attached-webcam cache, which neither issue describes."),
    (" The logs have seven sections, from the build to pylint.", ""),
    ("\n\nIn the run, `N` was 6.", ""),
    ("A Salt state run in test mode changed the qube anyway with the stock package, `qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41.noarch`.",
     "A Salt state run in test mode changed the qube anyway with the stock package. The package is `qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41.noarch`."),
    ("Written with AI assistance: AI agents built the packages and ran every test, Claude Opus 5.5 revised this text and GPT 6.3 Astra reviewed the revision, with nothing done by hand.",
     "Written with AI assistance: AI agents built the packages and ran the tests, Claude Opus 5.5 revised this text and GPT 6.3 Astra reviewed it, with nothing done by hand."),
]

total = {}
for f in FILES:
    p = os.path.join(ROOT, f)
    t = open(p, encoding="utf-8").read()
    for i, (a, b) in enumerate(R):
        n = t.count(a)
        if n:
            t = t.replace(a, b)
            total[i] = total.get(i, 0) + n
    open(p, "w", encoding="utf-8").write(t)
for i in range(len(R)):
    if i not in total:
        print("NOT APPLIED %d: %s" % (i, R[i][0][:90]))
print("applied %d of %d replacements, %d hits" % (len(total), len(R), sum(total.values())))
sys.exit(0 if len(total) == len(R) else 1)
