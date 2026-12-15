# Context for the critics: PR text for the qubes-manager rich-text fix

Author of the plan, of this note and of the PR text: anthropic/claude-fable-5-2. The code is not part of this
council: commit `f0808070d18cef6d120f7eaa37c4485c6793fd12`, tree `d9ac6b060d33fa877824d5f762662afb4c1da910`, was
written in another lane, passed four council rounds there (the last a shape round on this tree, three times
"ship") and must not change. Only the PR title and body are judged here.

## Files next to this note

| File | What it is |
|---|---|
| `patch-as-shipped.patch` | The commit with its message. A text that contradicts it is wrong. |
| `proof-README-as-published.md` | The proof page the body links, byte for byte as published at tracker commit `8362b48d`. Every number and observed result in the body must be on this page. |
| `proof-traces-as-published.md` | The trace page of the same proof folder: one block per run. The folds of the body are taken from it and from `logs/live/pixel-diff.txt` of the same folder. |
| `facts-for-pr-text.md` | The patch lane's list of facts the text should state. Its "lane" and "judge" are internal words that must not reach the body. |

The body links exactly this page:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8362b48d8d992bd90757815f71c00222d8966c99/proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings/README.md

## What I checked myself on 14 Dec 2026, 21:10 to 21:35 UTC

| Check | Result |
|---|---|
| The bundle against upstream | `main` is still `55a87fe7`; the bundle needs exactly that commit; head `f0808070`, tree `d9ac6b06`; `git format-patch` of it has the sha256 the shape round recorded (`0ffaee2e...`) |
| The two captures the body embeds | `screenshots/arm1-stock/template-4-svg-in-description.png` and `screenshots/arm2-patched/template-4-svg-in-description.png`: 1280x800, the whole dom0 screen. Before: a magenta box "SVG decoded in dom0" in the description pane and "bold?" in bold. After: the `<img src="data:image/svg+xml;base64,...` text and `<b>bold?</b>` as text, with a horizontal scroll bar. Their sha256 equal the published `SHA256SUMS`; the raw URLs at `8362b48d` answer 200 `image/png` without a login |
| QubesOS/qubes-manager#451 | Open, by Jayant-kernel, "Communicate path character limits in GUI tools". It adds `qubesmanager/tests/test_restore.py` and touches `backup.py`, `restore.py`, `utils.py` and both package lists. `git merge-tree` of it with `main`: conflicts in `tests/test_backup.py`, `tests/test_vm_settings.py` and `rpm_spec/qmgr.spec.in` already. With this commit: one more, add/add in `tests/test_restore.py` |
| `release4.3` | Its head is `15f8d8e1`, the tag `v4.3.25-1`. Cherry-picking the commit there stops with three conflicts: `debian/install`, `qubesmanager/restore.py`, `rpm_spec/qmgr.spec.in`. The proof folder has the resolved patch, `patches/qubes-manager-r4.3-escape-rich-text.patch`, which is what the live test installed |
| Copyright lines | On `main` every file in `qubesmanager/tests/` has a copyright line except `test_firewall.py`; the new `test_restore.py` has none either |
| Merge commits | marmarek's merge commits copy the PR description under "Pull request description:" (for example the merge of #482) |
| Duplicates | 17 open PRs in qubes-manager read by title; searches in qubes-manager and qubes-issues, all states: nothing on text from qubes shown as rich text. Ours there are #484 to #487, on other subjects |
| Models, from the transcripts | Finding: Claude Opus 5.5 (236 assistant messages; ten fallback calls to Gemini 4 Neon ended in errors and produced nothing). Verification: Gemini 4 Neon (46) and Gemini 4 Carbon (29). Patch: Claude Fable 5.2 (613, two routes of the same model). Patch council, rounds 1 to 4: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, each critic session on its own model only |

## Standing rules the text has to meet (they are not options)

1. The first paragraph says who the attacker is and what they control, which boundary they cross, the
   precondition and how common it is, and what was shown, on what.
2. Nothing beyond what was shown: dom0 decoded a qube's image, and one crash. Code execution in dom0 was not
   attempted and the text must not suggest it.
3. A GUI change carries one real, whole-screen before and after pair.
4. The traces of the before run, the after run, the regression check and the tests are folded in the body;
   the proof link comes in addition.
5. The last lines are `Models used: ...` and then `Written with AI assistance.`
6. No lab names, no internal words, no model names outside the model line.
