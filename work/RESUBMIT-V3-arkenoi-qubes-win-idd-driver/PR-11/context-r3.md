# Context for the shape round: arkenoi/qubes-win-idd-driver#11

Base: origin/main 8f8725a583cc19636a9bf73dbb801a624af2e2f0. Head: 86360ad27b45e38b263c158afebabb8565f390bf. Tree that would ship: 378c69163daf419565f80035d44542234a970b2f. Commits: 86360ad2 dom0/15: drop the title fallback that returned dom0 windows;cd78dfa9 policy: scope the dev qube's tag rules like its other grants;
git diff --shortstat origin/main HEAD:  3 files changed, 18 insertions(+), 39 deletions(-). The old PR head (written by another model, being replaced) had 23 insertions(+), 38 deletions(-).

## The decision (PLAN.md, after round 1)
## Choice (after round 1; answers in COUNCIL/<item>/round-1/RESPONSES.md)
Option 2, narrowed to the callers found. dom0/12: tag.Set and tag.Remove on `@tag:created-by-$DEV` only, tag.List
on `@tag:created-by-$DEV` and `@tag:win-idd-testbed`, tag names `*`. mgmt/10: delete the `@anyvm` block, keep the
owner's per-tag rules. 15(a): delete the title fallback. Two commits in PR #11 (one per bug), no split into two PRs
(the maintainer merges combined PRs, #2 and #3; #11 fixes issue #10, which reports both). The PR text states the
authority that remains.

## Round-2 RESPONSES.md (patch round; this round's evidence is in it)
# Round 2 (patch) responses, author Claude Opus 5.5

Critics: openai/gpt-6.3-astra failed with an empty answer after 11 s, so it is not counted. ai-gateway/gemini/gemini-4-neon
gave 2 blocking and 6 non-blocking points.
`git diff --shortstat origin/main HEAD`: before this round (head `668c052e`) `3 files changed, 16 insertions(+), 38
deletions(-)`. After it (head `86360ad2`, tree `378c69163daf419565f80035d44542234a970b2f`): `3 files changed, 18
insertions(+), 39 deletions(-)`. The growth is one comment line, from non-blocking point 4 (the installed policy's
header named the old scope). For comparison, the old PR head had `23 insertions(+), 38 deletions(-)`.

## Blocking

1. End-to-end runs and per-commit suites were missing. Fixed: they ran after the round started, so here is the
   evidence. CI's offline suites (`tools/tests/run-offline-suites.sh`), with `bash -n` on both scripts, ran on `main`,
   `5243fe40` and `668c052e`. Each run gave "100 green, 4 red, 1543 assertions over 104 suites", the same suites with
   the same per-suite outcome. The 4 red suites need `pwsh`, which this host doesn't have; they are red on `main` too.
   The rebuilt commits `cd78dfa9` and `86360ad2` change only comments and messages, and are being run again.
   End to end ran on bare-metal Qubes OS 4.3.2 (perf2bm, `qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0-4.3.15`,
   `qubes-gui-daemon-4.3.20`, Xen 4.19.6, KSM off). `main` and `668c052e` gave these results:
   - dom0/12 alone: on main the dev qube tagged, untagged and shelled into an unrelated qube; with the fix all three
     are `Request refused`. The child it created (tag `created-by-<dev>` given by qubesd through `admin.vm.Create`)
     can still be tagged `win-idd-testbed` and `win-idd-subject`, untagged, and shelled into. A dom0-tagged testbed
     qube can still have its tags listed and be shelled into.
   - mgmt/10 alone: the same refusals with the fix. A qube the dev qube creates through `admin.vm.Create.AppVM` can
     still get both harness tags and lose them again.
   - Both installed together: tag and shell into the unrelated qube are refused; both harness tags still work.
   - dom0/15: on main, the service returned a dom0 window for a halted testbed qube (manifest rule
     `title-fallback(no _QUBES_VMNAME)`); with the fix it returns nothing (rc=1). Every arm captured a running qube's
     terminal and the window of an HVM with no OS and no GUI agent. That HVM's stubdomain window carries
     `_QUBES_VMNAME(STRING) = "e2e-rv3idd-hvm"`, so it is caught by `_QUBES_VMNAME`.
   The three final arms (main, the final tree, and the final tree with both commits reverted, byte-equal to main) are
   running again on tree `378c6916`.
2. Commit 2's message. Fixed: the body now opens with the main clause, the behaviour is in present tense, the observed
   run is in past tense, and the pronoun is replaced by "the fallback". "other dom0 windows" became "dom0's own
   windows". Rejected: "spaCy is absent". The `style-check` wrapper runs `$HOME/venv-style/bin/python`
   (`/root/venv-style`, spaCy 3.8.21). Its spaCy detectors (W7, W12, S2, S3, S6) ran and are answered: both messages
   now give 0 failures and 0 warnings.

## Non-blocking

1. Accepted. Commit 1's body now ends: "Tag names stay open, so a new qube still joins the testbed without a dom0
   visit, and quick-upgrade.sh can still tag its subject win-idd-subject. The dev qube can still set any other tag on
   the qubes these rules cover."
2. Accepted. The first sentence now says "read and change the tags of any qube", which covers Get.
3. Accepted, in the message and in the comment: "Qubes OS tags them created-by-<dev-qube>, which only dom0 can set or
   remove" (`PROTECTED_TAG_PREFIXES` in qubes-core-admin `qubes/ext/admin.py` refuses both changes for any caller
   but dom0).
4. Accepted. The generated policy header now reads "Scope: qubes tagged win-idd-testbed, plus the tags of the qubes
   $DEV created."
5. Rejected, with evidence. This repository's commit messages carry no GitHub issue trailers. In `git log origin/main`
   (5,900+ commits) no message has a `Fixes #N`, `Closes #N` or `Related to #N` line; its `#N` are the owner's own
   list numbers. The PR body ends with `Fixes #10`, which closes the issue on merge, as C5.1's per-repository rule
   allows (the repository's log wins over the general form).
6. Accepted, in NOTES.md. `style_check --kind shape` counts 50 changed non-test lines. On the final tree, 39 of the 57
   changed lines are deletions: the `@anyvm` blocks, the title fallback and its comments. The 18 added lines are 4
   policy rules, two `echo` lines of the no-match message, and the comments that describe the new scope. No smaller
   change closes both bugs.

## Rendered policy dom0/12 installs for DEV=win-idd-mgmt, main vs this head
```diff
--- /srv/lanes/RESUBMIT-V3-arkenoi-qubes-win-idd-driver/work/render/29.main.policy	2026-12-16 04:04:03.389805684 +0000
+++ /srv/lanes/RESUBMIT-V3-arkenoi-qubes-win-idd-driver/work/render/29.final.policy	2026-12-16 04:24:05.885344909 +0000
@@ -1,5 +1,6 @@
 # Tag-based testbed access for the qubes-win-idd kit. Installed by
-# dom0/12-install-policy-tagged.sh. Scope: qubes tagged win-idd-testbed only.
+# dom0/12-install-policy-tagged.sh. Scope: qubes tagged win-idd-testbed, plus the tags of the
+# qubes win-idd-mgmt created.
 qubes.VMShell         *  win-idd-mgmt  @tag:win-idd-testbed  allow
 qubes.VMExec          *  win-idd-mgmt  @tag:win-idd-testbed  allow
 qubes.Filecopy        *  win-idd-mgmt  @tag:win-idd-testbed  allow
@@ -38,12 +39,14 @@
 admin.vm.Console      *  @adminvm  @tag:win-idd-testbed  allow target=dom0
 admin.vm.Console      *  win-idd-mgmt      @tag:win-idd-testbed  allow target=dom0
 
-# Let the dev qube tag/untag qubes itself, so a newly created test qube can be
-# admitted to the testbed without another dom0 visit. Deliberately NOT restricted
-# to the tag (a qube cannot yet carry the tag it is about to be given).
-admin.vm.tag.Set      *  win-idd-mgmt  @anyvm  allow target=dom0
-admin.vm.tag.Remove   *  win-idd-mgmt  @anyvm  allow target=dom0
-admin.vm.tag.List     *  win-idd-mgmt  @anyvm  allow target=dom0
+# Let the dev qube tag/untag the qubes it created, so a newly created test qube can be
+# admitted to the testbed without another dom0 visit. Qubes OS tags each of them
+# created-by-win-idd-mgmt, which only dom0 can set or remove. Never @anyvm: every rule above is
+# keyed on win-idd-testbed, so tagging any qube would extend all of them to it.
+admin.vm.tag.Set      *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
+admin.vm.tag.Remove   *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
+admin.vm.tag.List     *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
+admin.vm.tag.List     *  win-idd-mgmt  @tag:win-idd-testbed  allow target=dom0
 
 # dom0 helper services already installed by 04/07/10-install-*.sh. The services
 # themselves resolve their target from the qrexec argument, so a tag-scoped rule
```

## Rule lines (non-comment) of the head the end-to-end run tested (668c052e) vs this head: identical?
yes: same rule lines in dom0/12, mgmt/10 and dom0/15 byte-identical; only comments in dom0/12 differ

## Existing helpers searched
- dom0/15 already has owner_of() (dom0-set _QUBES_VMNAME) and capture(); pass 1 uses them; the head keeps both and removes the second caller (pass 2).
- mgmt/10 already has per-tag admin.vm.tag.{Get,List,Set,Remove} rules for created-by-win-idd-mgmt, win-idd-testbed and qwt-bench (lines 94-105); the head deletes only the @anyvm copies of the same verbs.
- dom0/12 has no per-tag tag rules; the head replaces the three @anyvm rules with created-by-$DEV (Set, Remove, List) and win-idd-testbed (List), the selectors the same file and mgmt/10 use.

## Searches for other callers (all in this repository on main)
- Every harness call that sets a tag targets a qube the same script created first with qvm-create: clone-guest.sh:43, clone-to-template.sh:37,60, checkpoint.sh:67, matrix.sh:1538,2981, prime-run.sh:279, quick-upgrade.sh:469,473, stability-e2e.sh:338, prime-selftest.sh:41, reprovision-usb.sh:91, clean-shot-template.sh:39. The only removal is quick-upgrade.sh:472 (win-idd-subject, on such a qube). Tag reads: rig-cleanup.sh:82,98, seed-private-job.sh:48, serial-rig.sh:82 (testbed qubes).
