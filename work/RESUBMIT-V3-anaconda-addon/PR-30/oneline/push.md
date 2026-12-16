# push.md: QubesOS/qubes-anaconda-addon#30 (pr-revision, one-line amend)

fepitre asked on 16 Dec 12:58 UTC (review comment 4946199391, in ryrona2's thread on qubes_os.py line 759) to put the wrapped statement on one line, because this repository doesn't enforce a line limit. The amended commit does only that.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-anaconda-addon/pull/30 |
| head branch | `fix/usb-keyboard-choice` (our fork) |
| base | `main`, `d19b7de1a14db30e59918a16077499faa7c2bb16` |
| PR head seen | `10761f1d38a72fb4e28b0c4fc748de4ecdbb5215` (tree `51f5b225...`) |
| new head (unsigned) | `675ffc75414308667f57788009266df3a0eacaf8`: one commit, same message, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, author date kept, no trailers |
| tree to push | `543bd61259c6f61196a34863846694f77c2e7501` (COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30-oneline-shape/round-1/TREE.txt) |
| bundle | `PR-30/oneline/qubes-anaconda-addon-30-oneline.bundle`, requires `d19b7de`, ref `refs/heads/fix/usb-keyboard-choice` |
| diff vs main | before 1 file changed, 3 insertions(+); after 1 file changed, 1 insertion(+) |

Steps:

1. Check nothing moved: `git ls-remote https://github.com/QubesOS/qubes-anaconda-addon refs/pull/30/head` gives `10761f1d...`, and `main` is still `d19b7de...` (or #30 still merges cleanly). No comment or review by someone else newer than 2026-12-16T12:58:06Z.
2. Fetch the bundle, check out `fix/usb-keyboard-choice`, re-sign the one commit with C639016166787AC6 (`git commit --amend --no-edit -S` keeps the tree), check `git rev-parse HEAD^{tree}` is `543bd61259c6f61196a34863846694f77c2e7501`, and force-push it to our fork's `fix/usb-keyboard-choice` once.
3. The PR body and title stay as they are (`PR-30/body.md`, sha256 782adff5..., is the posted body; no sentence describes the wrapping). Re-PATCHing it with the same text is harmless.
4. Publish `proof-for-publish/QubesOS__qubes-anaconda-addon__usb-keyboard/` as `proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/`. It adds the section "The one-line revision of 16 Dec" with the AST check, and logs/50-52 plus ast_check.py; all 43 earlier files are unchanged apart from README.md. The body keeps its 9abb3976 permalink: the end-to-end runs it links are unchanged.
5. Then post the reply item `RESUBMIT-V3-anaconda-addon-PR-30-oneline-reply` in the same thread (in_reply_to 4946199391).

Behaviour is unchanged: `ast.dump` of the file is identical at both heads (logs/ast-check.txt, sha256 4fd127d8... both), so the 12 Dec end-to-end proof holds for the new tree. py_compile passes and the noarch RPM builds from the amended tree.
