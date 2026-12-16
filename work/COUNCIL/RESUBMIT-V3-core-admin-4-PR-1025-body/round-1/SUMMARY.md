# Council RESUBMIT-V3-core-admin-4-PR-1025-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 42 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 0 not found | - | - | 39 s |
| reader title.txt: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 110 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-4-PR-1025-body/round-1/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qubesd can't create a disposable from a disposable template that carries a `created-by-*` tag naming a removed qube." WITH "qubesd can't create a disposable when its template has a `created-by-*` tag naming a removed qube."
- REPLACE "A restore with `qvm-backup-restore --paranoid-mode` leaves such a tag behind, because the disposable that restores the qubes is removed afterwards." WITH "`qvm-backup-restore --paranoid-mode` leaves such a tag behind when the restore disposable is removed."
- REPLACE "`admin.vm.tag.Set` fails the same way for such a tag (QubesOS/qubes-issues#9256)." WITH "Setting that tag with `admin.vm.tag.Set` also fails (QubesOS/qubes-issues#9256)."
- REPLACE "When a `created-by-*` tag is added, the admin and gui extensions look up the creator to apply its features. That lookup raises `KeyError` once the creator is gone." WITH "When a `created-by-*` tag is added, the admin and gui extensions look up the creator to apply its features. The lookup fails if the creator is gone."
- REPLACE "With this change, both handlers skip the creator's features when the creator doesn't exist. Disposables still copy the tag, and both handlers still apply the creator's features while that qube exists." WITH "Both handlers now apply the creator's features only if it exists. Disposables still copy the tag."
- REPLACE "The commit doesn't cherry-pick onto release4.3, because the lines around the change differ there." WITH "The commit doesn't cherry-pick onto release4.3 because the surrounding lines differ."
- REPLACE "I ran the live test on Qubes OS 4.3.2 with the stock qubes-core-dom0 4.3.53, then the same version rebuilt with this change, then stock again." WITH "I tested on Qubes OS 4.3.2 with stock qubes-core-dom0 4.3.53, then a patched rebuild, then stock again."
- REPLACE "On the stock package, `qvm-create --class DispVM`, `qvm-run --dispvm`, `admin.vm.CreateDisposable` and adding the tag with `qvm-tags` all failed with an empty response, and with the change all four worked." WITH "On stock, `qvm-create --class DispVM` and `qvm-run --dispvm` returned empty responses. So did `admin.vm.CreateDisposable` and adding the tag with `qvm-tags`. All four worked with the fix."
- REPLACE "A creator that exists still passed on its `tag-created-vm-with` and `set-created-guivm` features, and ordinary tags and disposables of the default disposable template worked on both packages." WITH "An existing creator still passed on `tag-created-vm-with` and `set-created-guivm`. Ordinary tags and disposables from the default template worked on both packages."
- REPLACE "The two new unit tests fail without the fix and pass with it, also with the branch merged into current main, and CI's commands gave the same failing tests on each commit as on main." WITH "Both new unit tests fail without the fix and pass with it, including after merging into current main. CI's commands showed the same failures on each commit as on main."
- REPLACE "The rebuilt package carried a backport to 4.3.53 with the same code lines, I didn't test Qubes OS 4.2, and the logs are on the" WITH "The 4.3.53 backport used the same code lines. I didn't test Qubes OS 4.2. Logs are on the"

### Reader

1. Creating a disposable fails if its template has a `created-by-*` tag referring to a qube that no longer exists. The change lets the disposable inherit the tag without trying to apply features from a missing creator.

2. Users who restore a disposable template in paranoid mode can no longer create disposables from it. They see “Got empty response from qubesd”. Setting a tag that names a missing creator through `admin.vm.tag.Set` also fails.

3. The admin and GUI extensions check whether the creator exists before applying its features. Disposables still inherit the tag.

4. The tag can legitimately outlive the creator. Only applying the creator’s features requires the qube to exist, so there’s no reason to discard the tag or fail the operation.

5. I’d check that both extensions still apply the expected features when the creator exists, that unrelated lookup errors still propagate, and that both disposable creation and `admin.vm.tag.Set` work with a missing creator. I’d also ask whether a separate `release4.3` backport is planned.

6. “Written with AI assistance: users reported the bug, and AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I’d want to see how the live test on 4.3.2 relates to the proposed change given the cherry-pick conflict, and whether the tests cover the existing-creator case.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-4-PR-1025-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The rendered text contains only a single-line PR title (`Tolerate created-by-* tags naming removed qubes [bug:mid]`) with no body or collapsed sections. From the title alone, this looks like a medium-priority bug fix to make `qubes-core-admin` tolerate `created-by-*` tags that reference qubes which no longer exist. No details about the failure mode, affected code paths, or implementation are present.

2. Not stated. The title implies that `created-by-*` tags referencing removed qubes are not tolerated today, but the text does not say what breaks, where it fails, or which users or workflows hit it.

3. Not stated. Beyond the word "Tolerate" in the title, the text does not say what the code changes or how those tags are handled (for example, whether they are ignored, preserved, or removed).

4. Not stated.

5. First, I would ask for an actual PR description explaining how a `created-by-*` tag ends up naming a removed qube, what exact error or broken behavior happens today, and what the patch changes. Second, because `created-by-*` tags govern Admin API policy permissions, I would check whether tolerating stale tags leaves dangling ownership tags on qubes and whether creating a new qube with the removed qube's name could inherit unintended access, as opposed to cleaning the tags up on qube deletion or rejecting them in specific paths. Third, I would check the diff to see which code paths are covered (such as XML loading, backup/restore, tag validation, or Admin API extensions) and verify that tests cover both the stale-tag case and normal `created-by-*` access enforcement.

6. None. The file consists only of the single-line title (`Tolerate created-by-* tags naming removed qubes [bug:mid]`), which I would not skip.

7. No, because there is no "Testing and verification" section in the rendered text; the file has only the title line. If one were present with no PR body above it, I would end up opening it just to find out what actually broke and how it was reproduced, which is a sign that the visible description is missing essential context.
