# RESPONSES, plan round 2 (critic GPT 6.3 Astra), author Claude Opus 5.5

## BLOCKING
1. Test-coverage sentence in the visible text: fixed, deleted.
2. Opening with review history: fixed. The body now opens with the symptom ("Listing attachments from the cache (fbe494a, reverted on main in 9d4e53d) broke `qvm-usb detach`, because ..."), then "This restores fbe494a with two fixes." The agreement attribution is gone from the body (ben's words stay in the item notes and in push.md).
3. Failed-detach evidence does not establish the rollback cause: agreed, fixed. In the cache-only run the wrong backend makes every detach fail, so case D there shows nothing about the rollback; it is removed from the cache-only fold and from the cache-only sentence of the testing fold. The rollback evidence now in the body: the unit fold quotes the arm with only the undo fix reverted (test_032 lists the device after a failed attach; test_033 lists nothing after a failed detach, expected [sys-usb+1-1]), from unit-arms.log section C; and the "With this PR" fold shows a failed detach, the device still listed with backend sys-usb, and the detach that works once the service is restored (v3-head2.txt, case D). A live build with the backend fix and without the undo fix was not run; the unit arm covers that combination, and the text claims nothing live for it.
4. Rollback wording broader than the code: fixed, "If the qrexec service exits with an error, they now restore the entry in the same port map." Exception scope unchanged (CalledProcessError).

## NON-BLOCKING
1. Option A and history: agreed; push.md uses one force-push with --force-with-lease against a6c13960 and the body does not narrate it. push.md's sentence about old commits is only for the judge.
2. Lookup and rollback placement: kept as is (shape round 2 ship).
3. Event paragraph: removed from the body; the event answer is in the inline reply in ben's thread (item -PR-65-ben-inline). PLAN.md's "inline reply already queued" is the state on this host: the item sits in JUDGE-QUEUE/items and prejudge, not done.
4. Test fixture: checked. TC_30_USBProxy_core3.setUp creates a new USBDeviceExtension per test (tests.py, setUp), and the direct `self.ext.devices_cache = ...` assignment follows the existing test_030 pattern, so nothing leaks between tests.
5. Title: took the prose round's cut title, `q-dev: restore the attachment cache with backend and rollback fixes [bug:mid]`. The suggested "fix failed detach and attach" would misname the first fix, which is about every detach, not only failed ones. PLAN.md's title line is the earlier draft; title.txt is the file that ships.
6. Mechanism wording: taken ("dom0 reads the description from that qube's QubesDB"; the two failure paths are one short clause each).
7. Verification wording: taken (temporary app qubes, Devices widget, scope and setup in their own sentence).
8. Baselines: taken ("4591e95, the last commit before the revert"); stock and restart logs stay on the proof page; mypy result is on the proof page (mypy.log) and one clause in the fold.
9. Proof and disclosure: PROOF_URL is replaced by the publisher with the republished folder, and the pipeline adds the per-step model table from the item's `models` field before the pre-judge. Disclosure shortened as suggested.
