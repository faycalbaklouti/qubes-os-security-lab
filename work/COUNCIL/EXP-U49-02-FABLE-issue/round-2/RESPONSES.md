# Responses, EXP-U49-02-FABLE-issue round 2

Written 2026-12-17 by anthropic/claude-opus-5-5 in lane EXP-U49-02-FABLE-A2. The issue was written again from a fresh
fact list (aws: /srv/qubes-lab/runs/completion-20261212/EXP-U49-02-FABLE-A2/facts-issue.md), built from the final diff
and the proof logs, not from the round-2 draft. Its council continues under item EXP-U49-02-FABLE-A2-issue (rounds 1-3), because
council.py stops this item after round 3. Every point below says what the new text does.

The critic listed as anthropic/claude-fable-5-2 ran as claude-opus-5-5 and returned nothing (failed or refused), so it has
no points and isn't named as a reviewer anywhere.

## openai/gpt-6.3-astra

| Point | Outcome |
|---|---|
| BLOCKING: the cause sentence says the default search reads the ZFS label of every block device | Accepted. The issue has no cause paragraph now. The PR states the cause in behaviour terms (the Qubes OS udev rules mark qube volumes and `zpool import` ignores the mark) and names every search the check covers (the default search, `-d`, `-s`, device paths stored in pool labels); since A2-pr round 1 it no longer describes how each search picks its candidates (the reader skimmed those sentences), so it can't misstate the default search. |
| BLOCKING: the workaround reads as a verified import | Accepted. The workaround sentence now says what the restricted search listed in the tests (`logs/20-arm-1-stock.log` section 1: `-d /dev/disk/by-id` offered extpool, lukspool and lvpool, no pool a qube wrote), and that pools on zvols have no such links. It no longer calls it an import procedure. |
| BLOCKING: the review disclosure doesn't match the council records | Accepted. The disclosure sentence is now built from the transcripts (model of each assistant message in the finder, verifier and writer lanes' `out.jsonl`) and from the `actual:` column of each council SUMMARY.md; failed or refused critics are not named. |
| Title conflates importing and mounting | Accepted: "imports". |
| Release line form | Accepted: "Qubes OS 4.3.2, with zfs 2.4.4-1 and 2.4.5-1 in dom0". |
| Summary repeats the mechanism and the effect | Accepted. The summary keeps the attacker, what it controls, the effect in dom0, the precondition and what was shown, once each. |
| Boot sentence generalizes from one configuration | Accepted with the narrower wording: on the tested system a reboot imported only the host pool from the cache file (`verification/logs/07-after-boot-2.log` lines 20-22). |
| "The label is read in" hides the actor | Accepted: the sentence is gone with the cause paragraph. |
| Fold summary implies install and cleanup | Accepted. The fold quotes one contiguous slice of `10-issue-repro.log` (lines 20-43), from writing the image inside the qube to the `qvm-ls` output, and its summary names those steps. |
| Other volume types compete with the main example | Accepted: the issue keeps the one LVM example; the PR and the proof page hold the other volume types. |
| Keep the six headings, Expected and Actual, the design reference, the fold and the PR pointer | Kept, except the PR pointer: the issue is posted first and the PR's `Fixes QubesOS/qubes-issues#N` line links the two on GitHub, so the issue needs no edit after the PR is open (facts-issue.md). |
| style-check S6 warning on the disclosure | The one-sentence disclosure is the required form; the WARN is answered in the lane SUMMARY.md. |

## ai-gateway/gemini/gemini-4-neon

| Point | Outcome |
|---|---|
| BLOCKING: the Actual behavior block splices the output of three commands without their command lines | Accepted. Actual behavior is now one plain sentence. The observed output sits only in the fold, as a verbatim contiguous excerpt in which every command line printed by `set -x` stands above its own output. |
| Brief summary pronoun "Its" and repetition | Accepted. The summary names the pool and the dataset explicitly and doesn't restate Actual behavior. |
| Expected links the plural "udev rules" to one file; "of"-phrase; "other" | Accepted. Expected now cites only QSB-078, the documented rule that dom0's LVM skips devices that qubes control, without "other"; the udev rules are left to the PR. |
| Fold summary has three code spans, a semicolon and a remark about the slow test system | Accepted: a plain summary phrase with the release and the package version, no semicolon, no remark. |
| Step 7 was never traced and leaves `/evil` | Accepted in part. The cleanup step keeps only the two commands the run executed (`zpool export evil` and `qvm-remove -f test-vm`, run by the cleanup part of `10-issue-repro.sh`; the log shows `export rc=0` and `/usr/local/bin: not a mount point`). The untested `rmdir /mnt/build` line is gone (see Carbon's blocking point). No further cleanup lines are added, because none was run. |
| Additional information: agentless cause sentence, abrupt boot sentence, "The fix is in", workaround scope, proof-link fragment | Accepted: (a) the cause sentence is removed; (b) the boot sentence states a limit of the problem on the tested system; (c) the issue doesn't speak of the fix at all: the PR's `Fixes` line links the two on GitHub, and the issue is posted first; (d) the workaround says what the search listed with the test qubes halted and that zvol pools aren't found that way; (e) the proof link is a full sentence. |
| The kernel-metadata claim isn't in the folded log | Accepted. The claim stays as one sentence in Additional information, and the proof README points to the raw ZFS debug lines (`verification/logs/08-f02-import.log` lines 25-29: `spa_tryimport: importing guestpool`, `spa_load(guestpool, config untrusted)`) and to the per-listing line of each arm log. |
| Models line pre-filled | Accepted (as GPT's third point). |
| Title "mounts" | Accepted: "imports". |

## ai-gateway/gemini/gemini-4-carbon

| Point | Outcome |
|---|---|
| BLOCKING: `sudo rmdir /mnt/build` fails with "Directory not empty" | Accepted. The line is removed; the cleanup step lists only the commands that ran. |
| BLOCKING: the root-cause sentence misstates the default scan | Accepted. The issue no longer explains the mechanism; the PR states the cause as in the answer to GPT's first point. |
| Repetition and run narration in Brief summary | Accepted. |
| Non-parallel precondition coordination | Accepted: the precondition sentence coordinates two parallel noun phrases. |
| bash's command hash can hide the planted `qvm-ls` | Accepted. The step runs `qvm-ls` in a new dom0 terminal, which matches the run: the trace came from a fresh login shell (`sudo -u user bash -l steps.sh`) that had not run `qvm-ls` before. |
| Ambiguous "It" in step 3 | Accepted: one sentence with a purpose clause. |
| Unlabelled splice in Actual behavior | Accepted (as Neon's blocking point). |
| Plural udev-rules link | Accepted (as Neon's point). |
| Proof-link fragment and incomplete log scope | Accepted: one sentence; the proof README lists what each log shows, including the kernel debug lines and the boot check. |
| Models line | Accepted (as GPT's third point). |

## Choice

All three valid critics chose the Bug report template with `[sec:mid]`, filed together with the qubes-zfs PR. Kept.
