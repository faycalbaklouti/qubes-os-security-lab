# Evidence and scope

`logs/` contains this verifier's records. The numbered logs cited below are in [the original lane](../EXP-U63/logs/). The original reports, test changes and images belong to that lane. None of them count as a second experiment here.

The verifier ran the R4.4 development build, with KSM on at the KVM host and off in dom0. `logs/v01-finding01.log:1-10` identifies the guest and packages. The 12 installed file hashes in `logs/01-dom0-update.log:53-64` match [the archived source hashes](../EXP-U63/logs/03-upstream-hashes.txt) for core `fb2b66d8a11b`, Whonix `cc2b3689` and Kicksecure `a889f199`. This comparison covers the listed files, not every package or a live R4.3 system.

## 01

The guest ID, active template and root source agree on both sides of the change (`logs/v01-finding01.log:17-43,81-105`). The guest received a time value after a refusal. The daemon records the changed decisions at lines 147-153. The reverse direction has separate guest and daemon evidence at lines 235-295 and in [the journal extract](logs/02-journal.log). The limited status check returned an answer. One other call returned 127 despite an allow decision. Permission alone does not prove a service ran.

The tags and denial returned on a later change and after a daemon restart in the recorded trials (lines 156-173,182-215). The evidence does not support saying the wrong permissions always last until shutdown. The Kicksecure case tested the add-on flag, not a separate Kicksecure installation (lines 523-601). The privileged precondition and limited observed effects are why I propose low priority.

The verifier wrapper exited 0, but 25 policy helper calls failed with a Python syntax error, first at lines 45-50. They supply no policy decisions. The original lane recorded the [prompt](../EXP-U63/logs/86-f01-issue-steps-final-a.sh.log#L39), [user denial](../EXP-U63/logs/87-f01-issue-steps-final-b.sh.log#L18) and [Cancel click](../EXP-U63/logs/88-qmp-cancel-click.log). Its logs 21, 23 and 25 describe a test change and revert, not a shipped fix.

## 02

The direct and refill runs separately show invalid saved state, failed restart and recovery: [30](../EXP-U63/logs/30-f02-p1-stock.py.log#L53) lines 53-110 and 127; [31](../EXP-U63/logs/31-f02-p2-stock.py.log#L46) lines 46-112 and 143. In the latter, the replacement failed during refill, not when starting the already loaded qube. Management of all qubes could be interrupted. The record shows no independent guest control over the prior administrative change or access to another qube's data.

For the direct path only, [33](../EXP-U63/logs/33-f02-p1-fixed.py.log#L53) lines 53-70 and [35](../EXP-U63/logs/35-f02-p1-reverted.py.log#L98) lines 98-124 show recovery and recurrence. [36](../EXP-U63/logs/36-f02-fixed-followup.py.log#L17) lines 17-30 show the new disposable used the newly selected root. That experiment does not settle which root was intended. [Tracker note](../EXP-U63/finding-02/tracker-note.md).

## 03

[60](../EXP-U63/logs/60-f03.py.log) lines 60, 83 and 106 show three consistent shutdowns. At lines 131 and 190, Xen had no domain and libvirt reported it shut off, but qubesd reported it running. Starts failed at lines 139 and 198. Lines 165 and 224 show recovery. This concerned the same qube. Forced timing and host KSM preclude inferring a natural failure rate. [Tracker note](../EXP-U63/finding-03/tracker-note.md).

## 04

[40](../EXP-U63/logs/40-f04.py.log) lines 24-58 distinguish a working 3,071-byte value from two failed writes that remained in management state. Lines 67-108 show a failed start with a 4,096-byte value, a paused domain and successful cleanup. Lines 115-126 show the smaller control worked. No guest-only control of this setting was shown.

The separate key-name validation issue is a duplicate of [the earlier tracker patch](../../../tracker/patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch#L43), lines 43-86 at `e5fc6edda4b7`. That patch does not address value size. [Tracker note](../EXP-U63/finding-04/tracker-note.md).

## 05

[50](../EXP-U63/logs/50-f05.py.log) lines 16-39 show the new property, a stale cached target and subsequent agreement. No actual transfer to the wrong destination was shown. Lines 53-75 show a working 4,300-digit count, two longer failures and a still active daemon. The long-count observation was also recorded in [EXP-U62](../EXP-U62/SUMMARY.md#L32). The [earlier verifier](../EXP-U36-ver/SUMMARY.md#L22) found the Unicode variant rejected. [Tracker note](../EXP-U63/finding-05/tracker-note.md).

## 06

[70](../EXP-U63/logs/70-f06-a.py.log) lines 39-53 distinguish the shipped refusal from an opt-in test policy. Lines 81-89 show one interleaved record, with all 300 second-sender records still present. Lines 91-120 show success replies but a zero-byte file on a full volume.

[71](../EXP-U63/logs/71-f06-b.py.log) lines 19-36 show none of the second sender's 150 lines in the journal query. The [earlier verifier](../EXP-U36-ver/SUMMARY.md#L24) found all 200 in another run. [72](../EXP-U63/logs/72-f06-c.py.log) lines 11-18 identify only the first sender's unit. The second sender had no entry to inspect. A common rate limit is a hypothesis. Storage at emergency priority in log 71 line 60 does not establish terminal broadcast. [Tracker note](../EXP-U63/finding-06/tracker-note.md).

## Disposition

The earlier checks covered upstream search results, the tracker, submissions, prior lanes and the queue. No exact submission for 01 was identified in the checked material. This is not a complete, current clearance of every linked thread. The issue text matched the [last reviewed draft](../COUNCIL/EXP-U63-F01-ISSUE/round-4/SUMMARY.md). Its style warning was the single model disclosure sentence, which lists all contributors by role.

The [queue rules](../JUDGE-QUEUE/README.md#L3) route entries to workers for posting and call for a proof permalink. Line 47 of the existing draft still contains `PROOF_URL`. No posting job or public proof was created. Nothing was pushed, posted or mailed.

The verifier model record is from `EXP-U63-ver/out.jsonl` on the lane host. Before compaction the initial attempt ended in error without tool calls. Neon issued the live run. The later OpenAI review used the completed run and existing journal. It did not execute the follow-up scripts. The [original model record](../EXP-U63/SUMMARY.md#L48) distinguishes the Opus rerun from earlier work on EXP-U36, which included Gemini. Independence here is relative to the author of EXP-U63.
