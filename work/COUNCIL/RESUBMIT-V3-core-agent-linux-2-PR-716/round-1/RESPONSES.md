# RESUBMIT-V3-core-agent-linux-2-PR-716 round 1 (plan): answers

Author of the answers and of the code that follows: Claude Opus 5.5 (this lane), 16 Dec 2026. One valid critique
(GPT 6.3 Astra, blocks submission, 4 blocking points). `git diff --shortstat` against main: before the round (tree
236b1bcf) 1 file changed, 18 insertions(+), 3 deletions(-); after it (commit 711bea95, tree 1ece608c) 1 file changed,
12 insertions(+), 1 deletion(-). The diff shrank.

## BLOCKING

1. Single-caller `error_dialog()` that repeats the desktop selection. **Accepted.** The rewrite has no helper: the
   failure branch picks kdialog or zenity inline, each call followed by `|| :` so the saved exit status is kept even
   if the dialog fails. Option 3 of the plan.
2. Merging stderr into the size (the stub result). **Accepted, fixed in the owner.** I checked it with the real
   checker instead of stubs: the repository's `qubes-fs-tree-check` built in the CI image, run by the script from
   main, from the posted head and from the rewrite, with `LD_PRELOAD=/nonexistent-lib.so` so the dynamic loader
   writes to the checker's stderr during a successful check (`PR-716/scratch-t716.txt`). Rather than keep the single
   capture, the rewrite leaves the success path exactly as on main (`size=$(...)` without `2>&1`) and only when the
   check fails runs it once more with `2>&1 >/dev/null` to collect the message for the dialog. The first run already
   printed the message to stderr, as on main. The second walk happens only after a refusal; it stops at the first
   refused entry. This is the variant lane w2b had noted as the smallest (TRACKER-NOTES.md). The critic asked not to
   walk twice; I prefer it over a temporary file or fd juggling, because the success path then can't differ from
   main at all, and a refused copy is not a path where a second short walk costs anything a user notices.
3. No tests. **Rejected, with the reason.** `TestFilecopy` in qubesagent/test_tools.py tests qfile-agent and
   qfile-unpacker, not this wrapper. The wrapper calls `/usr/lib/qubes/qubes-fs-tree-check` and
   `/usr/lib/qubes/qrexec-client-vm` by absolute path, so a unit test would have to rewrite the script under test
   with sed before running it (what my scratch check does, and why it stays a scratch check). None of the script's
   earlier commits added a test (`git log -- qubes-rpc/qvm-copy-to-vm.gnome`). The behaviour is a dialog in a GUI
   session; it is shown live with Thunar and whole-screen screenshots on the built package, which this lane runs
   again for the new tree.
4. One fold for two runs. **Accepted.** The body gets the bold Testing and verification fold first, then one plain
   fold each for before, after and the regression checks, each with the command and its decisive lines; the full
   logs stay on the proof page.

## NON-BLOCKING

- Owner is the shared wrapper: agreed, the change stays in qubes-rpc/qvm-copy-to-vm.gnome.
- Keep status 2 and the `+allow-all-names` path: kept unchanged (the rewrite touches only the `status -ne 2`
  branch).
- Wording of sentence 1, "before it asks dom0", "doesn't display stderr": taken into the commit message; FACTS.md
  takes them too.
- "proven live (published proof, same tree)": no longer applies, the tree changed; the live run is repeated on
  packages built from the new commit, and the RPM shebang rewrite is noted in the proof.
- Commit, title, disclosure: subject kept, `Fixes QubesOS/qubes-issues#10621` last in the commit, `[bug:mid]` on the
  title only, disclosure one sentence, model list only on the proof page (the pipeline writes it).
- Reusing 8ea20ab1: no longer reused for the code; its subject is kept. New commit 711bea95; a patch round and a
  shape round run on it before anything ships.

## Decision

Code: rewrite as above (inline dialog, second check only on failure). Text: option 1 with separate folds per run.
