# DOCS-PROOFS-10-A2, round 2: responses

Critic: GPT 6.3 Astra (`openai/gpt-6.3-astra`), cut pass and reader test. Result: clean, lead restated.
`git diff --shortstat` against the base before this round: 26 files changed, 949 insertions(+), 696 deletions(-).

## Cuts

55 cuts were applied by the tool (1 not found). Taken as written unless the line says otherwise.

- og16 lead, watcher sentence: taken.
- og16 "The same cases ran twice on Qubes-Whonix:": taken.
- og16 "Patrick Schleizer's key": taken.
- og16 "The VM overlays were deleted after the run.": taken.
- qubes-whonix 11, `replace-ips` sentence: taken.
- qubes-whonix 11, "the qube's IP": taken.
- issue-10, "They compare upstream `replace-ips` ...": taken.
- issue-10, "The fixed script also skips config files ...": taken.
- uwt lead: in part. "In Whonix, curl is a wrapper that adds ..." The cut ("The Whonix curl wrapper adds ...") drops the fact that the `curl` command itself is the wrapper, which the rest of the page depends on.
- uwt "The proposed patch was such a parser": taken.
- wf22 "The TCP-only rule ...": taken.
- lockdown, result script, recovery script, third trial: taken (three cuts).
- advisory 20, "each ran on live Qubes OS 4.3.2": taken.
- advisory 20, "Silently skipping a deny ...": taken.
- advisory 20, "The same deny using the template name ...": taken.
- dispvm-fetch 2, two commits: in part. Keeps "PR description", because the PR links the record from its description: "... one for the fix and one for its tests. The PR description links ...".
- dispvm-fetch 2, HTTPS remotes: taken.
- dispvm issue-1, 25 checks: taken.
- win-idd 11, two cuts: taken.
- win-idd issue-10, two cuts: taken.
- qports, withdrawn patch: taken.
- qports, "The test chained three qubes": taken.
- qports, shared dom0: taken.
- qports, attempt 8: in part. The cut joins two clauses with a semicolon (S6). Now "Only the firewall results of attempt 8 are used. That part finished before its git part failed."
- qusal 147, "Both trees supplied unmodified files.": taken.
- qusal 148, three cuts: taken.
- keepass, rofi sentence, auto-lock, notifications: taken.
- keepass, wait: in part. "The wait is unchanged" loses who leaves it unchanged. Now "The patch doesn't change that wait. A keyboard shortcut runs the script in the background."
- securedrop 2071, revision result: taken.
- issue-2070, two cuts: taken.
- fwupd, two cuts: taken.
- grub, configure flags and ISO: taken.
- libvirt detach, two cuts: taken.
- libvirt vpd, lead: taken, then the first sentence reworded so it names no code (style-check lead WARN): "Two unrelated, low-impact bugs remain on libvirt master. Both were checked at `1ee0aa4abda9` on 2026-12-12, ..."
- libvirt vpd, "Only the statistics are wrong.": taken.
- usbip four fixes, two cuts: taken.
- vhci v2, two cuts: taken.
- vhci v3, "labels": taken.
- vhci v1, compiler: in part, without the semicolon: "The template uses gcc 16.2, and the VM kernel was built with gcc 14.3."
- vhci v1, first pass: taken.
- xen-blk lead: taken.

## Reader

Answer 5:

- replace-ips page, nine cases against eight rows: fixed. The two file descriptor checks are now two rows, so the table has nine case rows and the summary row.
- Alpine build logs: not recoverable from this lane. They are in neither the tracker folder nor the lab copy of the published folder (`M2/publish/ayakael__qports__mail-series`), and a search of the lab host found no `atb-patched.log`. The page says they were not published; SUMMARY.md lists it as a follow-up.
- xen-blk "today": fixed. The sentence now says the kernel that Qubes shipped on 12 Dec 2026.

Answer 6:

- "The results match the table above." Deleted. The next sentence gives what matched.
- "This checks that ordinary USB/IP use still works with the patches applied." Deleted. The heading says it.
- "Nothing here depends on timing or memory (accounting)." Kept: required next to every KSM statement.
- "Only host names, addresses and instance IDs would be replaced for publication." Kept: it tells a reader that the logs are as written.
- "No claim in the mailed series was contradicted." Kept: it answers the one question of a reader coming from the mail.
- "The throwaway qubes, template and policy file were removed afterwards." Kept: the proof rules ask for the cleanup to be recorded.

## Added before round 3, with sources

- GRUB page: on 14 Dec Mike Gilbert noted that the 12 Dec mails had not reached the list, and the reply to him, copied to the list, links the two patch files (JUDGE-QUEUE `done/MAIL-GILBERT-GRUB.md`).
- vhci v1 page: our RFC v2 2/4 was withdrawn on linux-usb on 14 Dec 2026 in the reply to his v3 (JUDGE-QUEUE `done/USBIP-YL-reply.md`: "I withdraw 2/4 and recommend your patch for the VHCI side").
after round 2 edits:  26 files changed, 952 insertions(+), 701 deletions(-)
