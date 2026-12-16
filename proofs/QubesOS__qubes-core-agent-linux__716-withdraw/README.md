# QubesOS/qubes-core-agent-linux#716: why the pull request was withdrawn

The posted version reads the file checker's error output into the same variable as the total size, so the pull request is withdrawn. Its head is `ea469216`. Text on that output during a successful check becomes part of the size. The progress bar's arithmetic then fails on it.

The pull request shows the checker's error in a dialog when "Copy to other qube" or "Move to other qube" refuses a file (QubesOS/qubes-issues#10621).

The branch captures the check with `2>&1`:

```
if output=$(/usr/lib/qubes/qubes-fs-tree-check \
    --allow-symlinks --allow-directories --machine -- "$@" 2>&1); then
```

`main` (`573c5c05`) captures stdout only, so the size stays a number.

## Scratch check (16 December)

The check ran in a Fedora 44 container with bash 5.3.9 ([size-check.sh](scripts/size-check.sh), [full output](logs/size-check.txt)). The script builds the checker from both trees and runs each tree's capture on a 4-byte file. Then it evaluates the progress bar's expression `$((100 * pos / size))` under the options of the copy script (`set -e -o pipefail`).

A missing preload library puts text on stderr during a successful check. The dynamic loader prints a warning for it, and the checker still exits 0.

| Tree | Stderr | Captured size | Progress expression |
|---|---|---|---|
| `main` | empty | `4` | `0` |
| `main` | loader warning | `4` | `0` |
| `ea469216` | empty | `4` | `0` |
| `ea469216` | loader warning | the warning text, a newline, then `4` | `arithmetic syntax error in expression` |

The decisive lines:

```
== posted: if output=$(/usr/lib/qubes/qubes-fs-tree-check  --allow-symlinks --allow-directories --machine -- "$@" 2>&1); then
LD_PRELOAD=/nonexistent-lib.so: exit 0, captured size: $'ERROR: ld.so: object \'/nonexistent-lib.so\' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.\n4'
  4: arithmetic syntax error in expression (error token is ": ld.so: object '/nonexistent-lib.so' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.
```

The scratch check runs the capture and the expression, not the whole script in a file manager. It doesn't show what the user sees when the expression fails.

## Why it wasn't revised

The rewrites kept the message apart from the size, and reviews turned each of them down. One ran the checker a second time to get the message, and reviewers rejected the second run. Another kept the error output in a temporary file. Then every copy needs a writable temporary directory.

With an unusable temporary directory, that version exits when it creates the file, before the check runs. The script on `main` creates no file there ([mktemp-check.txt](logs/mktemp-check.txt)). A fix that handles both cases needs more design than fits this pull request. QubesOS/qubes-issues#10621 stays open.

Written with AI assistance: the AI ran the scratch checks and wrote this page, and nothing was checked by hand.

<!-- models: QubesOS/qubes-core-agent-linux#716 -->
## Models used for each step of QubesOS/qubes-core-agent-linux#716

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | the bug: a person (QubesOS/qubes-issues#10621; attribution record, lane IF2), the flaw of the posted head (stderr read into the size): GPT 6.3 Astra, plan round 1 of council RESUBMIT-V3-core-agent-linux-2-PR-716; reproduced by Claude Opus 5.5 (this lane, 16 Dec, size-check.txt) |
| verification | Claude Opus 5.5 (12 Dec, lane IF2; attribution record), Claude Opus 5.5 (this lane, 16 Dec: scratch checks size-check.txt and mktemp-check.txt in the Fedora 44 CI image and on aws2; earlier live runs of tree 1ece608c on bare-metal Qubes OS 4.3.2; transcripts out.jsonl, attempt-1/out.jsonl and attempt-2/out.jsonl on aws2 show only Claude Opus 5.5) |
| code | posted head ea469216 by Claude Opus 5.5 (lane IF2; attribution record); the rewrites of this lane (711bea95, 32140389, 891bfb97, all Claude Opus 5.5) are not shipped; nothing is pushed |
| review | unknown before posting (attribution record: judge JQ-IF2 has no session record), GPT 6.3 Astra (this lane: rounds 1-3 of council RESUBMIT-V3-core-agent-linux-2-PR-716; r2-patch round 1 and r3-patch round 1, both blocking), GPT 6.3 Astra (reply round 1: cut and reader test, clean; council RESUBMIT-V3-core-agent-linux-2-PR-716-withdraw) |
| text | closing comment by Claude Opus 5.5 (prose_writer.py --kind reply in a clean context; /srv/prose-writer/RESUBMIT-V3-core-agent-linux-2-PR-716-withdraw/MODEL.txt; Fable unavailable at the writer gate), cuts by GPT 6.3 Astra, sentence splits and disclosure by Claude Opus 5.5 (this lane; since the 16 Dec hold fix the disclosure line names the cuts by GPT 6.3 Astra); proof README by Claude Opus 5.5 (this lane) |
| kind judgement | [bug:mid] stays on the title; no security claim (unknown for the original tag, kept; Claude Opus 5.5, this lane) |
| decision | withdrawal decided by the orchestrator on 16 Dec 10:00 UTC (ORCHESTRATOR-DECISIONS.md: a block in either r3 round means withdraw), after the r3 patch round blocked (Claude Opus 5.5, this lane) |
<!-- /models: QubesOS/qubes-core-agent-linux#716 -->
