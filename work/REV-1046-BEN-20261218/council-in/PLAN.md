# PLAN: answer ben-grande's review of QubesOS/qubes-core-admin#1046 (body edit and reply)

ben (issuecomment 7837353740, 18 Dec 10:14 UTC): "Some tables of the description are rendered as code and not as markdown
table." and, quoting "Testing and verification": "This is using benchmarks from R4.3, not R4.4. You can do both on the
table." His last paragraph (other startup cases, separate PRs) is handled by another lane; the reply only says so.
No code change is asked for, so the branch (head f191e17f, tree 12a7c7a7) stays as it is.

## 1. Tables shown as code
Cause (GitHub POST /markdown, gfm, context QubesOS/qubes-core-admin): the folds "Restart and load in qubesd, nested Qubes OS
4.4" and "Load of qubes.xml, bare metal Qubes OS 4.3.2" paste the output of summarize.py, which prints Markdown tables, inside
a ``` fence. The blank line after each </summary> is there; the fence is the only cause.
- A. Keep the command in a short code block and put its tables after it as Markdown; summarize.py prints its titles as plain
  lines, so its output pastes as is (no ## headings in a PR body).
- B. Drop the fold tables, since the Testing table holds every number. Loses the call counts (sorts and `__lt__` per load),
  which show why the change helps.
- C. Keep the fences and reformat as aligned plain text. Still code, which is what ben objected to.
Preference: ben asked for Markdown tables, so A (B loses decisive lines; C ignores the comment).

## 2. Both releases in the Testing table
- A. One table, rows are measurements, columns are before and after for R4.3 and for R4.4 (ben: "do both on the table").
- B. One table per release. Two tables where he asked for one.
- C. Ten rows (measurement x release), two columns. Longer, harder to compare within a release.
Preference: A. The row labels keep the run counts as now; one short note gives the environment of each cell (restarts nested
in QEMU/KVM on both releases, loads on bare metal for R4.3 and nested for R4.4, KSM off everywhere) and says to compare
within a release, because machines and qubes.xml copies differ between the releases.
New runs: R4.4 load (nested lab, offline A/B like the R4.3 bare-metal one: 16/116/316 qubes, 5 rounds x 10 loads per arm),
R4.3 restart (fresh nested R4.3.2 lab, packages built from release4.3 d092db8b with and without the fix commit, interleaved
sessions as on R4.4, 2 x 20 restarts per arm at 316 and 116 qubes). Each new run also gets its decisive-lines fold.

## 3. What stays
Every other line of the approved body (visible what-and-why, behaviour paragraph, unit fold, issue line, disclosure) stays
byte for byte, except where a sentence must say which release it is about. Numbers only in the bold Testing spoiler.

## 4. Reply
- A. Short top-level comment: tables fixed; what was measured where for R4.4 and R4.3; other startup cases are being looked
  at for separate PRs. No numbers (they are in the body), no dates.
- B. Repeat the table in the reply. Duplicates the body.
Preference: A (D5.1: answer first, one reference, no recap; ben's own comments are a few lines).

## Choice
1A, 2A, 3 as written, 4A. Writer: prose_writer.py (Claude Opus 5.5, Fable unavailable); one cut-only prose round on the changed
parts of the body and one round on the reply. No plan round: the brief fixed the table layout (rows are measurements,
columns before and after for each release) and the reply decides nothing (it concedes and reports).

## Outcome (18 Dec, 13:40 UTC)
- 1A done: the folds hold the command in a one-line code block and the tables as Markdown; GitHub renders 7 tables
  and no table inside a code block (checks/render-body.txt).
- 2A done. R4.4 load: 935 -> 472 ms with 316 qubes (nested, 50 loads per arm). R4.3 restart: 26003 vs 25988 ms with
  316 qubes and 4742 vs 4659 ms with 116 (nested, 40 runs per arm): within the run-to-run spread. The text says so and
  why (the block extension's uncached libvirt calls, cached on main since bec21370).
- Councils: REV-1046-BEN-body round 1 and REV-1046-BEN-reply round 1, both GPT 6.3 Astra, both clean.
