# Round 1 responses (author: Claude Opus 5.5)

Critic: openai/gpt-6.3-astra (one valid critique). Its choice, option C, is taken. `git diff --shortstat` against the
base: before this round (PR head) `2 files changed, 17 insertions(+), 8 deletions(-)`; planned branch `1 file changed,
1 insertion(+), 1 deletion(-)`.

## Blocking

1. "Unsigned" commit. Accepted as a wording fix in the plan, no code change. The lane leaves the commit unsigned because
   the judge signs every commit at submission with C639016166787AC6 (qubes-code-quality C5.4; JUDGE-QUEUE README; the
   brief: "unsigned (the judge signs)"), and pushes only the tree whose `git rev-parse HEAD^{tree}` the shape round
   recorded. Signing doesn't change the tree hash. PLAN.md and the queue notes now say so.

2. The claim must not exceed the fix. Accepted. The visible text will say what the fix does (git checks the signature
   of the commit that is installed, so an unsigned tip is refused) and its limit (the keys still come from
   `maintainers.asc` in the same clone, so the key gpg prints is what the user checks, as the prompt on line 118 asks).
   The merge condition stays as a separate compatibility fact (critic's non-blocking point 5). Both get a test: a
   command-level run with a tip signed by a throwaway key outside `maintainers.asc` (expected: refused), and one where
   the tip adds that key to `maintainers.asc` and is signed with it (expected: passes, and gpg prints the throwaway key).
   That second case is the limit, now shown instead of only stated.

3. Regression coverage. Partly accepted:
   - Lint: accepted. Both invocations from the guide (`**/*.sh` and the separate `shellcheck --external-sources
     qvm-create-windows-qube`) run on base and branch, with the output in a fold.
   - Templates: accepted. Full `install.sh` runs with a Fedora 44 template and with a Debian 13 template as the default
     template: the branch with the genuine tip on both, and with the tampered tip on both.
   - Installed file and exit status per run: accepted (already planned).
   - Real GitHub check kept distinct from the mirrored installer runs: accepted.
   - Creating a Windows qube with the installed program: rejected. The branch changes one argument in `install.sh` and
     nothing in `qvm-create-windows-qube`; each genuine-tip run compares the installed file with upstream's
     `qvm-create-windows-qube` by sha256, so a Windows install would test code this change leaves byte-identical. The
     guide asks for Windows creation when the change touches creation (section 3; the 12 Dec Windows runs were for the
     cleanup hunk in `qvm-create-windows-qube`, which is now gone). Cost on the shared host: QWT must be installed into
     dom0 under the host lock and each install takes about 25 minutes.

4. `Fixes` would close an issue that still describes two other problems. Accepted, by correcting the issue: our own
   issue QubesOS/qubes-issues#11392 (no comments, nothing quoted) gets an in-place edit that keeps only the signature
   problem, as D3.1 and D3.8 ask (one problem; when a fix exists, the issue stays short and points to the PR). It is
   queued as its own item, applied before the PR revision. A non-closing reference would leave the security issue open
   after its fix is merged, which costs the maintainers a manual close. The cleanup problems go to our tracker as a note.

5. "Shown live" placeholder. Accepted. FACTS.md will carry the observed effect from the new runs (stock `install.sh`
   copied the unsigned tip's `qvm-create-windows-qube` into dom0 `/usr/bin`; the branch stopped at the check), the
   environment, results, limits and the proof link go into the bold Testing and verification fold, and the plain folds
   carry the decisive lines of before, after, the reverted control, normal use and lint. The proof link is `PROOF_URL`,
   replaced by the publisher with the permalink.

## Non-blocking

1. Keep the command, change only its argument: already so.
2. Drop the traps: done. The tracker note uses Qubes terms ("the resources qube stays connected to its net qube").
3. One commit, subject as proposed, tag only on the PR title: done.
4. Grounds wording that separates installing from running: accepted. FACTS: an attacker who controls the cloned
   repository and holds no maintainer key can add an unsigned commit; stock `install.sh` copies that commit's
   `qvm-create-windows-qube` into dom0 `/usr/bin`, the program users then run in dom0. Shown: the copy into dom0.
5. Merge condition: accepted with a test (blocking point 2): the installed commit needs a signature from a key in
   `maintainers.asc`; a tip signed by any other key is refused. GitHub's web-UI merges are named as an example only.
6. Mirrors, KSM, no implied online install: accepted; the fold names the mirror substitution, the proof records KSM off.
7. Text after the final shape round, from the final facts: planned that way.
