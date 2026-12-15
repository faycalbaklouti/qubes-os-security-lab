BLOCKING: none

NON-BLOCKING:
- The relay proof, Setup paragraph, has "Its `guest_run_ps` function didn't change between the two commits on `main` named above." This breaks W7/W9: the paragraph names three commits, `4e65cd724ae6`, `ad7da1c68d90` and `f30bc100`, and the release commit can also be read as being on `main`. It also breaks T7: RESPONSES.md 3 compared only the two endpoints with `cmp`, so "didn't change between" says more than was checked. | Replace it with "Its `guest_run_ps` function is the same at `ad7da1c68d90` and at `f30bc100`."
- The audit page, "What was audited", has "Up to `f30bc100`, a commit from that afternoon, the relay didn't change, and neither did the `guest_run_ps` function of the helper." The sentence gives no starting point, which breaks T7. The function did not exist at the release, and the only check was endpoint equality (RESPONSES.md 3 and 15-Dec edit 4). The relay proof scopes the same claim correctly ("at the release and at every later commit the audit read"). | Replace it with "At `f30bc100`, a commit from that afternoon, the relay source and the helper's `guest_run_ps` function were still the same as at `ad7da1c68d90`."
- The same paragraph has "Every upstream revision in the table was the current head on 14 December 2026, the two QWT-NG forks included. The exception is `arkenoi/qubes-win-idd-driver`, ...". The sentence says "every" and the next one takes it back, which breaks S8/T7. | Replace it with "Except for `arkenoi/qubes-win-idd-driver`, every upstream revision in the table was the current head on 14 December 2026, the two QWT-NG forks included. That repository kept getting new commits on `main` that day."
- The same paragraph has "Its live test ran the release `v4.3.49-agent4d1cd03`, an earlier commit with the same relay source." A release tag is not a commit, which breaks W9. The relay proof says "tag `v4.3.49-agent4d1cd03`, commit `4e65cd724ae6`". | Replace it with "Its live test ran the release `v4.3.49-agent4d1cd03`, tagged at an earlier commit with the same relay source."
- The same paragraph has "The `qwt-ng` helper came later: it was added on `main` on 11 December 2026." The U33-F08b row of the same page already says this, which breaks D1.5. "came later" also implies the release tag predates 11 December, and no page or log shows the tag date (T7). | Delete the sentence. The row already carries the fact.
- The audit corrections row has "The advisory describes a fix shape without the retry problem, which this audit didn't build." Its "which" attaches to "the retry problem", the nearest noun, which breaks W7. | Replace it with "The advisory describes a fix shape without the retry problem. This audit didn't build that fix."
- The advisory, "Am I affected?" step 2, has "If this prints a version, treat the qube as affected, whatever the version". The driver check alone doesn't make a qube affected: the page's own lead sentence also requires an attached device from another qube, which step 1 checks. This breaks T7. | Replace it with "If this prints a version, the qube has the affected driver, whatever the version:" and keep the rest.
- The renumbering to 67 leaves a gap at 66 if FINDINGS-EXP-U32 is dropped or renumbered before it publishes. The text is fine, but nothing re-checks the number at publish time. | At push, the judge runs `ls advisories/*/6[67]-*` on the tracker head and records the result in the note. Once published, the number stays unchanged so links stay valid.

Checked and correct:
- No "66" link remains in the five pages. All three incoming links point to `67-MEDIUM-OPTIN`.
- `LogicalSectorSize  : 4096` and `LogicalSectorSize  : 512` match run 5 exactly, two spaces included.
- The QWT-NG log lists `Xen PV Storage Host Adapter`.
- "This audit didn't build or test the three checks" matches VERDICTS ("The reworked fix has not been built or run").
- The "(15 December 2026)" status lines match RESPONSES.md 15-Dec edit 3.
- The `Models used:` reviewer list matches the council records: Fable 5.2 reviewed for real in rounds 2 and 3.
- Every page line in docs-pages.patch is also in docs.patch.

CHOICE: Keep number 67 and leave 66 for the other unpublished lane (FINDINGS-EXP-U32). Renaming a published advisory later would break the commit permalinks used in upstream posts, and the tracker never rewrites published names. A gap in the numbering costs less than a collision.

VERDICT: ready after the non-blocking changes
