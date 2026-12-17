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
