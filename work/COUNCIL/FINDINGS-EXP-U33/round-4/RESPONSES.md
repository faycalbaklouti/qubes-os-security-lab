# Round 4 responses (FINDINGS-EXP-U33, prose, author anthropic/claude-opus-5-5)

`git diff --shortstat` before the revision: 28 files changed, 4188 insertions(+). After: 28 files changed, 4191 insertions(+). The changes are in the five pages only. The audit table has one row per QWT-NG fork and a sentence about where its revisions come from, and the relay proof's Setup states the QWT-NG commits again. The other edits replace wording. The logs and scripts did not change.

Round 4 had two valid critiques, from GPT 6.3 Astra and Gemini 4 Carbon. Claude Fable 5.2 returned only a one-line preamble (173 bytes; the round summary shows that the refusal fallback ran part of that turn on Claude Opus 5.5), and Gemini 4 Neon returned an empty file, so neither is a review.

Checks for this revision. On the lab clones, `qubes-vmm-xen-windows-pvdrivers` `origin/master` and `origin/release4.3` are both `b3a10ee8e659` ("version 4.2.1"). The commit `e81f45fda982`, which the table showed as the upstream revision, is an older ancestor, left behind by a stale local branch, with the same submodule pins and no change under `src/libxenvchan`. At `b3a10ee` the submodules pin `xenvbd` `db1af4dede92`, `xenvif` `94853a036fb3`, `xennet` `cea857289225`, `xenbus` `1647577a1f2e` (from `github.com/omeg/xenbus`) and `xeniface` `7b8732cba3e0`. The six other Qubes repositories have the revisions of the table at `origin/HEAD`. The installer head is tagged `v4.3.0-1`, the GUI agent head `v4.2.3`, the QubesDB head `v4.3.4`, and the others carry only builder tags. On a blobless clone of `arkenoi/qubes-win-idd-driver`, the tag `v4.3.49-agent4d1cd03` points to `4e65cd724ae6`, and `ad7da1c68d90` is 117 commits later. The relay source is identical at the tag, `ad7da1c68d90`, `fb242b3c` and `f30bc100`. The `qwt-ng` helper is absent at the tag (added in `c0b5baed` on 11 December), and its `guest_run_ps` function is identical at `fb242b3c` and `f30bc100`.

## openai/gpt-6.3-astra

### Blocking

1. "Corruption through reads follows from the code" states an inference as fact. **Accepted, changed.** The audit corrections row now reads "The code suggests that reads could also corrupt Windows memory. No run showed that.", in line with the advisory ("cannot be ruled out").
2. The audit table presents unverified revisions as Qubes Windows Tools 4.3.0-1 pins. **Accepted, changed.** The column is now "Qubes revision". A sentence above the table says that the PV driver package at `b3a10ee`, version 4.2.1, pins the five driver commits, that the other Qubes rows give the revision read with its version tag where it has one, and that the build record of Qubes Windows Tools 4.3.0-1 wasn't checked, so the table doesn't say which revisions the package was built from. The check also found that the pvdrivers row showed the older `e81f45fda982` as the upstream revision. That row now reads `b3a10ee`, version 4.2.1, and "same", which is the head the second pass and the final review read. The intro of the audit page now says the audit read the drivers "at the commits that the Qubes PV driver package pins". The advisory's Affected versions row no longer says the driver "is built from" that commit. It says the package pins it.

### Non-blocking

1. The log keeps only 96 bytes of each read. **Accepted.** The proof says so, and the marker and zero observations now refer to those bytes. The "Not tested" item says the start of both reads came from the shifted offsets.
2. "After the stock driver was restored, they came back". **Accepted.** Now "such bytes came back, but no tagged lines of the other process".
3. "gives up after 5,010 ms" is simulated time. **Accepted.** Now "stops after 501 steps, 5,010 ms of simulated time".
4. The fixed relay is skipped only when no earlier build exists. **Accepted.** Now "In a fresh qube without an earlier build, the compile step then fails and the script skips the fixed relay."
5. "that series" on the audit page has the wrong antecedent. **Accepted.** The bullet now gives the maintainer's answer as written: the batch hypercall series is being upstreamed, and Qubes OS will update the drivers once it's fully there.
6. The QWT-NG forks share one row. **Accepted.** One row per fork.
7. "blank 128 MiB test disk". **Accepted.** Now "an unformatted 128 MiB test disk": the image holds the marker lines.
8. Remove "So Windows qube memory crosses the qube boundary into the storage qube." **Rejected, with the reason.** The sentence is the boundary slot of the security grounds, which the description skill (D4.1) and the brief put first. The classification row is a summary of it, not the statement of the grounds. In round 3, Claude Fable 5.2 listed the grounds-first form as a decision that needs no change.


## ai-gateway/gemini/gemini-4-carbon

### Blocking

1. The QWT-NG commit is not the release, and "the helper" was not unchanged. **Accepted, changed, after the clone check above.** The relay proof's Setup now says that the qube ran the 4.3.49 release (tag `v4.3.49-agent4d1cd03`, commit `4e65cd724ae6`). It says that the audit read the source and wrote the prototype at `ad7da1c68d90`, a later commit on `main`, and that the relay source is the same at every commit the audit read. It also says that the `qwt-ng` helper isn't part of the release and that its `guest_run_ps` function is the same at every commit read. On the audit page the QWT-NG row shows `ad7da1c68d90` on `main`, the sentence under the table says the live test ran the release with the same relay source, and the F08b reason adds that the helper isn't in the 4.3.49 release.
2. Pin and head entries in the audit table. **Accepted; already changed for GPT 6.3 Astra blocking 2.** The pvdrivers row reads `b3a10ee`, version 4.2.1, "same". For the untagged heads of `qubes-core-agent-windows`, `qubes-windows-utils` and `qubes-core-vchan-xen`, the column is now "Qubes revision", and the sentence above the table says that the table doesn't claim which revisions the package was built from. That is the second option the critique gives.

### Non-blocking

1. The QWT-NG forks share a row. **Accepted; already split** (same change as GPT non-blocking 6).
2. "they came back". **Accepted; already changed** (same change as GPT non-blocking 2).
3. Pronouns. **Accepted.** "The three checks haven't been built or tested." and "It also compared those paths with the patch series ...".
4. S2 subjects. **Accepted.** "A live test showed the leak on bare-metal Qubes OS 4.3.2, ..." and "This folder doesn't publish the scripts of runs 3, 5 and 6, or those of the earlier run below."
5. Decisions that need no change, and the follow-ups. **Noted.** SUMMARY.md lists the `WORKAROUNDS.md` entry and the question about the file name of the audit page as follow-ups for the documentation lanes.

## Mechanical checks after the revision

`style-check --kind issue`: 0 FAIL on all five pages, one S6 WARN on each `Models used:` line. That line stays one sentence in the format the description skill defines. `render_md.py --check`: 0 errors. The audit table was rendered again and looked at on a phone: the text fits, and the third column scrolls sideways like the other tables on that page.

CHOICE: unchanged: one `sec:mid` advisory in folder `02`, nine `bug:low`, one refuted, and no prototype patches published.
