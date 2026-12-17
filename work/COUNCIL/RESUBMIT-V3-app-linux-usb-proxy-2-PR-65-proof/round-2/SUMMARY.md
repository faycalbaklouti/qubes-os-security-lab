# Council RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-proof, round 2 (prose, QubesOS/qubes-app-linux-usb-proxy), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut README.preview.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 46 s |
| reader README.preview.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## README.preview.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-proof/round-2/cut-README.preview.md` (12 cuts applied, 0 not found in the text).

### Cuts

- DELETE "He asked for two things."
- REPLACE "And the cache shouldn't change before the attach or detach really happens, without bringing back duplicated events." WITH "The cache should change only after attach or detach succeeds, without duplicate events."
- REPLACE "For a port already in the cache, the QubesDB watch defers attachment changes until the call ends. It then compares the attachments again." WITH "For cached ports, the QubesDB watch defers attachment changes until the call ends, then compares the attachments again."
- REPLACE "A second attach or detach of a port is refused while one runs." WITH "Only one attach or detach can run per port at a time."
- REPLACE "The host state is in the first line of each log." WITH "Each log starts with the host state."
- REPLACE "The first is the PR head before this revision, 227e4ad. The second is this branch, built from a commit with the final tree `642897d8`. The third is this branch without the QubesDB hold." WITH "The builds cover the previous PR head (227e4ad), this branch (tree `642897d8`) and this branch without the QubesDB hold."
- REPLACE "Case G shows why the hold is there. The backend writes the attachment to QubesDB before the attach call in the frontend ends." WITH "In case G, the backend writes the attachment to QubesDB before the frontend's attach call ends."
- REPLACE "Not covered: only one backend and one device were used, and the Devices widget wasn't used." WITH "The tests used one backend, one device and no Devices widget."
- REPLACE "A failed detach was forced by a `qubes.USBDetach` that exits 1, or that runs the real detach first and then exits 1." WITH "To force a failed detach, `qubes.USBDetach` exited 1 either immediately or after the real detach."
- REPLACE "An unplug during a call was only tested in the unit tests." WITH "Only unit tests covered unplugging during a call."
- DELETE "One gap is left."
- REPLACE "The CI's mypy command finds no issues on the branch" WITH "CI's mypy command finds no issues on this branch"

### Reader

1. This revision makes it safe to list USB attachments from the cache again. It fixes incorrect attachment state after failed operations and prevents duplicate notifications when QubesDB reports a change before the operation returns.

2. On the previous PR head, attaching to a paused frontend leaves a nonexistent attachment in the cache, so the user cannot retry after unpausing. Detaching from a paused backend removes a real attachment from the cache, so the user cannot detach the device even though it remains accessible in the frontend. Stock 4.3.6 passes both cases.

3. The handlers update the cache after qrexec succeeds. For cached ports, the QubesDB watch defers attachment changes until the call finishes, then compares the attachments again. Only one operation can run per port. The revision also restores cached attachment listings and corrects the backend in the listed `Port`.

4. Waiting for success avoids recording an operation that failed. Deferring QubesDB notifications prevents duplicate events: without the hold, five attaches produced ten attach events. Comparing again catches a real device change even when the call returns an error. Serializing operations prevents two calls from acting on the same port concurrently.

5. I would ask:
   - When can an attach start on an uncached port, and how often can users encounter the remaining duplicate event?
   - Does “dropped on any exception” mean invalidating the cache entry and rebuilding it from QubesDB? The failed-detach results show that a valid attachment remains listed.
   - Does the port check distinguish identical port names on different backends? The live tests used only one backend.
   - What happens when a device is unplugged and reconnected during an operation? Only the unit tests covered unplugging.

6. I would have skimmed or skipped these sentences:

   > This is the proof for the revision of QubesOS/qubes-app-linux-usb-proxy#65 that answers ben-grande's review of 17 Dec 2026.

   > The commits are in branch-patches/.

   > Their hashes change when the commits are signed, but the trees don't.

   > Each log starts with the host state.

   > The other qube is the frontend.

   > It also ran three builds of the repository's spec, made in a Fedora 41 container (build/).

   > e2e/run-v4.sh runs nine cases per package, and e2e/all-v4.sh swaps the packages under the lab lock.

   > The event logs of cases G, H and I are next to them.

   > Each run ended with the stock package back, `rpm -V` clean and both qubes removed (e2e/restore.txt, e2e/swap-log.txt).

   > From the lanes' transcripts and records, refusal fallbacks included.

   I would also skip the entire “Models used for each step” table. Its internal review history makes it difficult to find the actual attribution.

7. There is no collapsed “Testing and verification” section in this preview. The results are already visible. I would open one in the PR to check the paused-qube cases, the event counts with and without the hold, and the remaining uncached-port race.
