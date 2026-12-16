# FACTS: closing comment on QubesOS/qubes-core-qrexec#261

One top-level comment, posted right before the pull request is closed without merging. Write it from this list only. Four to six sentences of plain prose, then at most one short code block with the decisive log lines given below, then the proof link. No headings, no bullet lists, no bold. No offer or condition ("let me know", "happy to"), no apology formula, no history of how the PR was reworked, no design proposal or list of options for a fix. Do not write a disclosure line; it is added after you.

| # | Fact | Place |
|---|---|---|
| 1 | Decision: I'm closing this pull request without merging it. | first sentence |
| 2 | Reason: it breaks qrexec for a qube that still runs an older agent. On 16 December I ran a reworked version of this change (it also reads and writes the long messages in parts, like this branch) on a bare-metal Qubes OS 4.3.2 machine. With the change in dom0 and the official 4.3.15 agent in the target qube, a call with a 4,500-byte argument from another qube made the target's qrexec-daemon exit, so the target had no qrexec until it was restarted. | one or two sentences |
| 3 | Why that matters: with the official dom0 packages only the calling qube loses qrexec on such a call; with the change, one qube can make another lose it. dom0 and templates with different versions are normal while an update is in progress and for qubes whose templates update later. | one or two sentences |
| 4 | This branch itself (head 2e2737bf) was not run in that test; it probably behaves the same, because it also sends the command line to the agent in parts. | one clause, keep the word "probably" |
| 5 | Correction: the description says long dom0 command lines already worked with the official packages. That is wrong. The earlier run used `qvm-run`, which passes the command to `qubes.VMShell` on standard input, so no long command line was sent. On 16 December `qrexec-client -d` with a 5013-byte command line made the official 4.3.15 daemon exit. | one or two sentences |
| 6 | QubesOS/qubes-issues#11377, which tracks the underlying bug, stays open. | one sentence, reference written exactly as QubesOS/qubes-issues#11377 |
| 7 | Decisive log lines (verbatim, from the 16 December run; quote exactly, inside one code block, with these one-line labels as plain lines before the block or as comments; do not add other lines): | code block |

Decisive lines for fact 7 (copy exactly):

```
# change in dom0, official 4.3.15 agent in the target: a 4,500-byte call from another qube
qrexec-daemon[3582251]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan send buf, exiting
# official 4.3.15 packages: qrexec-client -d with a 5013-byte command line
qrexec-daemon[3581821]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan send buf, exiting
```

| 8 | The full log and the script are on the proof page: write the link as PROOF_URL (exactly this token; the publisher replaces it), for example "Full log: PROOF_URL". | last line |

Leave out: unit test counts, the commit split, the council or any review process, lab and qube names, process IDs other than those in the block, kernel and Xen versions, the crossing-messages limit, any proposal for how to fix it.
