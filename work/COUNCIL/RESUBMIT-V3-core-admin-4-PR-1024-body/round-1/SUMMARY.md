# Council RESUBMIT-V3-core-admin-4-PR-1024-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 20 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-4-PR-1024-body/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- DELETE ", for example with "file pool cannot export running volumes","
- REPLACE "On an error, qubesd waits for the target's `qubes.Backup` service to exit before it closes the service's input." WITH "On error, qubesd waits for the target's `qubes.Backup` service to exit before closing its input."
- REPLACE "The first fix waits for the target only after its input is closed, which is where the code already waits." WITH "The first fix keeps only the existing wait after closing the target's input."
- REPLACE "A failing target is still reported with its error." WITH "qubesd still reports target errors."
- REPLACE "Once the sender has failed, nothing makes room in the full queue, so the error marker can't be queued." WITH "Once the sender fails, no space opens up for the error marker."
- REPLACE "The second fix queues the error marker in a task and cancels that task when the sender fails." WITH "The second fix queues the error marker in a task and cancels it if the sender fails."
- REPLACE "It uses the helper the function already uses to cancel the producer." WITH "It reuses the helper that cancels the producer."
- REPLACE "Both fix commits cherry-pick onto release4.3 without a conflict." WITH "Both fixes cherry-pick cleanly onto release4.3."
- REPLACE "The `qubes/backup.py` changes in those builds are the ones from the two fix commits." WITH "The builds used the two fix commits' `qubes/backup.py` changes."

### Reader

1. This fixes two ways a backup to another qube can hang. In one case, qubesd and the target wait for each other. In the other, the producer waits for space in a queue nobody is draining.

2. Qubes OS 4.3 users backing up to another qube can get stuck if reading the source fails, they cancel the backup, or the target stops accepting writes while the send queue is full.

3. The first fix closes the target's input before waiting for it to exit, preserving target error reporting. The second makes queuing the error marker cancellable and cancels it if the sender fails.

4. Closing the input lets a healthy target exit. Cancelling the pending queue operation avoids waiting for space that will never become available. The second fix reuses the existing producer cancellation helper.

5. I'd check that cancellation and source errors still reach the caller, that a target failure reports the original error, and that neither fix leaves pending tasks or a running backup service. I'd also check whether the tests reliably exercise a full queue.

6. “It reuses the helper that cancels the producer.”

   “Both fixes cherry-pick cleanly onto release4.3.”

   “Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I'd want to see whether the live tests reproduced both hangs, including the full queue case, and whether an ordinary backup still completes successfully.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-4-PR-1024-body/round-1/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "when a backup fails or is cancelled" WITH "on failure or cancellation"

### Reader

1. This fixes a hang in the backup process. It affects backups that fail or are cancelled.

2. A failed or cancelled backup can hang. Who is affected is not stated.

3. It prevents the hang. How it does so is not stated.

4. Not stated.

5. Which failure and cancellation paths hang? Does the fix clean up child processes and temporary files, preserve the original error, and leave successful backups unaffected?

6. None. I read the entire title.

7. Yes. I'd want to see both failure and cancellation reproduced before the fix and confirmed to terminate afterward. No testing section was visible in the supplied text.
