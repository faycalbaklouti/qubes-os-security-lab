# RESPONSES: council RESUBMIT-PROSE-anaconda-addon-30, round 2 (prose)

Author: Claude Opus 5.5 (this session moved from the anthropic route to the ai-gateway-anthropic route of the same model after a provider failure). Valid critique: GPT 6.3 Astra, 3 blocking points. Gemini 4 Neon and Gemini 4 Carbon both stopped at the 900 s limit after one opening line, so neither counts as a review. For round 3 the evidence they went looking for is given as context files (the proof README and a code-excerpts file), and the author's question asks the critics to judge from those files.

## GPT 6.3 Astra

B1 Folds omit output and commands; CI is only a summary. Accepted for the run folds, partly for CI.
- Each run fold now has the complete output of both checks: logs 30, 31 and 32 (first boot, read from the dom0 disk) and 44, 45 and 46 (after a reboot). The one change is the expanded mount point, an internal mount name, shown as `$MNT`, the variable the script itself uses. The fold says so, and the render checks that every other byte matches the published log at tracker 608db4e1.
- The commands are the two published scripts, pasted verbatim in one "Commands used in all three runs" fold, with how each ran. They are the same for all three runs. With the scripts repeated in every run fold the body measures 64,985 characters against GitHub's 65,536 limit; with them once it is 56,398. So each run fold names the script and links it. offline.sh, which opens and mounts the disk, is linked and not pasted, because it holds the lab disk passphrase and internal device names.
- CI: the four job logs are 52,102, 496,172, 197,077 and 41,468 bytes (786 KB together, fetched from GitLab's raw logs on 15 Dec), far over the body limit. The fold keeps the API record, which gives each job's status, links each raw log and says each ends with "Job succeeded" (checked on all four). Their tails also print runner upload tokens, which don't belong in a PR body. This is the rule for traces that can't fit: the complete relevant section, plus the link.
- Logs 45 and 46 begin with lines from commands the log doesn't record. The fold says what those lines show and doesn't make up the commands.

B2 The one visible change isn't demonstrated; screenshots of the sequence. Partly accepted.
- Accepted: my round-1 reason was imprecise. The screen does differ after the untick, leave, return, tick sequence, and no run covered it. The text now gives that sentence its real status, a consequence of the code with its reason, using "will": `get_selected()` reads a greyed-out box as unticked (gui/spokes/qubes_os.py lines 79-84 on main, in the code-excerpts context), and the keyboard box depends on the sys-usb box (D0 W4, T7).
- Rejected: a new screenshot pair, for three reasons. First, maintainer practice in this repository: the last behaviour change to this screen, #23, came from marmarek's review ("IMO it would be better to check memory amount here, and uncheck the option if it's less than 16GB, instead of having it enabled here, but in fact not enabling preloading.", 2 Aug 2025). It was merged after his own manual test ("Pull request tests do not include installer, so I do that manually.", 7 Aug 2025), with no screenshot. No PR in this repository has an image (0 of 30, STYLE-PROSE-PRS data), including #15, which added this very box. Second, scope: #366 is marmarta's rule for desktop GUI PRs whose purpose is a visual change. This PR changes what the screen saves, and its effect, dom0's policy, is shown as text traces, the form the media rule asks for with terminal output. Third, cost and proportion: the 12 Dec run kept no VM disks (its SUMMARY.md: "All VM disks deleted"). A capture needs a fresh install and two new first boots, for a side effect the maintainer meets within seconds in the manual test he already runs. If a maintainer asks for the capture, a new run can provide it.

B3 The security paragraph doesn't state the demonstrated decision. Accepted: "On a fresh Qubes OS 4.3.2 install with the box unticked, dom0 accepted a keyboard connection from sys-usb." It comes before any code name, and the untested typing follows it directly.

Non-blocking:
- Sentence 1: accepted, "ignores your choice when you untick ...".
- Precondition: accepted and split. "The bug affects users who keep sys-usb and untick the keyboard box. Setup selects sys-usb by default unless Qubes OS runs from a USB disk." `started_from_usb()` returns true when any mounted filesystem is on a USB device, so "runs from" matches the code and the disabled box's label ("you are using USB disk").
- "But its label says": accepted, "Its label discourages leaving it ticked when a non-USB keyboard is available.", with the permalink.
- Cause wording: accepted in substance. "`apply()` saves every check box except the keyboard box. So the setup service keeps the detected default: on if setup found a USB keyboard, off otherwise." The reverse case follows from it with no live claim.
- "Assigns the save operation to the widget": accepted. "So setup now saves the keyboard box as off in that state, as it already does for the mouse box."
- Disk copies: accepted. "Before the first boot, I kept qubes-anaconda-addon-4.3.4-1 from the ISO on one copy of the installed disk and installed an RPM built from `main` plus this commit on the others."
- Repeated policy results: accepted. The stock result is stated once, in the security paragraph; the verification paragraph gives the fix's result ("`deny` instead of `allow`") and the regression run.
- Folds readable on their own: accepted. Each run fold carries the IOMMU and "Setup networking" note itself.
- Salt pillar consequence (FACTS X3): accepted as a short fold, "From the code, not run: a sys-usb created after setup", with permalinks to the lines it follows from (tasks.py enables the pillar and leaves pillars enabled; qvm/sys-usb.sls takes the keyboard policy from it).
- Model-line WARN: kept as the disclosure format requires; the unknown finder stays explicit.

CHOICE (amended C) is the one used.
