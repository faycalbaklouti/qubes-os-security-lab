# QubesOS/qubes-anaconda#43: decision

**Rewrite, and the code comes out the same.** Our records say a Gemini model wrote the PR's patch, so I wrote the two deletions again from the stock scripts. They are byte-identical to the PR's. The patch description, its `From:` line, the file name and the outer commit message are new. The branch changes, so the queue item is a `pr-revision`.

## State of the PR (read without credentials, 14 Dec 2026 13:50 UTC)

- Open, base `main` 388f85b, head f5dbb1b, one commit: adds `0048-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch` (70 lines) and its `Patch0048:` line. The commit message ends with a `Co-authored-by` trailer for a tool.
- No review and no comment by anyone else on the PR.
- QubesOS/qubes-issues#11406 (labels `security`, `diagnosed`, `pr submitted`): marmarek on 12 Dec 19:03 UTC, "Ok, we can disable OEMDRV as an extra hardening". The last comment by another person there is from 13 Dec 12:01 UTC.
- Read again at 14:09 UTC on 15 Dec: unchanged (head f5dbb1b, no review, no comment, issue last updated 13 Dec 15:21 UTC, `main` at 388f85b). Claude Opus 5.5 (lane attempt 8) read the final diff, both commit messages and the two touched stock scripts in full, checked that the patch applies to them (`patch -p1 --dry-run`, exit 0), checked the bundle against the tree of shape round 6 and ran the checker again (0 failures, 0 warnings). The decision and the code stay as they are.

## The problem

The installer's dracut stage acts on any attached volume labeled `OEMDRV`. Without an `inst.ks` option it loads `/ks.cfg` from it. In every boot that did not ask for the driver disk menu, also with `inst.ks=`, it applies driver-update RPMs from it, and the installer does not check their signatures. Neither shows in the boot menu.

## Owner note (written before judging the code)

- Owner: two generators in upstream Anaconda's dracut module. `dracut/kickstart-genrules.sh` registers the udev rule that fetches `/ks.cfg` from `LABEL=OEMDRV` (its `""` case). `dracut/driver-updates-genrules.sh` registers the one that runs `driver-updates` on it (`DD_OEMDRV`). Nothing else in the dracut stage acts on the label.
- Existing helper: upstream has no switch for either rule. Qubes OS has its own unattended path, the boot entry "OEM installation (with kickstart file)", which passes `inst.ks=hd:LABEL=QUBES_OEM` and goes through the `hd)` case of the same script.
- Sibling: stage 2 only hides such disks from the destination list (`ignore_oemdrv_disks`); it fetches nothing.
- Places the patch changes: those two scripts, through one new patch file and its `Patch0048:` line.

## Who wrote the PR's code, and what I did about it

The attribution study (`RESUBMIT-ATTRIB/attribution.json` on the lab host) assigns the PR's patch to Gemini 4 Carbon (lane EXP-U9-ver, 12 Dec). Code a Gemini model wrote gets a rewrite before it goes out again. So the hunks in the revision are mine: I read both stock scripts in full, made a fresh clone of the patched Anaconda tree and typed the two edits there (lane transcript of 14 Dec, the two `edit` calls on `src/work43/dracut/`). Only afterwards did I compare them with the PR's hunks.

I considered two smaller forms and rejected both. Deleting only the `else` branch would leave `DD_OEMDRV` behind as a variable that is always empty. Leaving the loop's comment alone would leave a comment that names a rule which no longer exists, on the line above a changed one.

## Why this code

- It only deletes: inside the patch, 2 files, 2 insertions and 13 deletions. Each rule is removed in the script that registers it, together with the variable and the comment that only served it. There is no second place and no new code.
- It is how this patch queue turns off upstream behaviour: a short deletion patch (0034 "Do not add resume= to the kernel cmdline").
- marmarek agreed to disabling OEMDRV as a whole, not one half.
- The result is byte-identical to the PR's hunks (checked with `diff` on everything from the first `diff --git` line of both patch files). For a deletion of two blocks there is one sensible form.

## What did not meet the rules, and what changed

| | PR head f5dbb1b | Revision |
|---|---|---|
| Patch `From:` | `faycalbaklouti@users.noreply.github.com`, which does not link to the account | the commit identity, `133955468+faycalbaklouti@users.noreply.github.com` |
| Patch description | says the RPMs go "into the installer overlay and target system"; the runs showed the installer only. It does not say that the driver rule also runs with `inst.ks=`, or that default boots lose the disk wait | one condition per rule, the precondition for an attacker, the lost disk wait, the issue reference |
| Subject | `dracut:` prefix | no prefix, as the 15 commits the repository guide kept since December 2024 (section 5) |
| File name | `0048-dracut-do-not-autoload-...` | follows the new subject; `Patch0048:` matches |
| Outer commit | repeats the description, tool co-author trailer | "Add 0048-... to the queue." and `Fixes QubesOS/qubes-issues#11406`, as 98e5609 did for patch 0042 |

| | `git diff --shortstat` against `main` 388f85b |
|---|---|
| PR head f5dbb1b | 2 files changed, 71 insertions(+) |
| Revision (tree 0b28108a4026929e8a37962504ad5c2707c42f8b) | 2 files changed, 78 insertions(+) |

The seven extra lines are all in the patch description: one condition per rule, the precondition and the consequence, the boot entry's full name, the sentence about the lost disk wait, and the issue reference with its blank line. The code inside the patch did not change.

Duplication record (C3.7): places in the dracut stage that act on the `OEMDRV` label: 2 on `main`, 0 on the PR head and on the revision. No expression was added.

## What must keep working, and how it is checked

Boots of the R4.3.2 ISO's Xen, kernel and initrd in a KVM VM, with the two hook scripts taken from `anaconda-dracut` RPMs built from `main` and from the revision:

1. A default boot reaches the installer, with and without an `OEMDRV` drive attached.
2. `inst.ks=hd:LABEL=...:/ks.cfg` still loads that kickstart.
3. `inst.dd=hd:LABEL=...` still applies that driver disk, and bare `inst.dd` still shows the menu.
4. The OEM entry's arguments (`inst.ks=hd:LABEL=QUBES_OEM`) still load its kickstart, and with the revision no longer apply driver updates from an `OEMDRV` drive that is also attached.

## Noticed, left out of this PR

- Our issue text on #11406 says the `QUBES_OEM` entry is not affected. That is wrong for the driver-update half, which also runs with `inst.ks=`. It is a fact for the prose step, not a code change.
- The upstream comment in the `cdrom` case still mentions the "5 sec wait for OEMDRV feature". Changing upstream comments that the fix does not need would only add lines to carry.
- Stage 2's `ignore_oemdrv_disks` and its `/run/install/ks.cfg` branch stay: the first only hides disks, and every fetched kickstart reaches stage 2 through the second.
- The 12 Dec proof took the hook scripts from the patched source tree after `rpmbuild -bp`, while the PR text said they came from a built RPM. The new runs use RPMs built from the branch.

## Who wrote what

Revision (14 Dec): code hunks, patch description, commit messages, plan, test harness and runs by anthropic/claude-fable-5-2. Council critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5, ai-gateway/gemini/gemini-4-carbon (record: `COUNCIL/RESUBMIT-CODE-anaconda-pr43/`).

First version (12 Dec), from the attribution study: finding by Claude Fable 5.2 (EXP-U9), verification, patch and first text by Gemini 4 Carbon (EXP-U9-ver), review and final text by Claude Opus 5.5 (judge JQ15-U9).
