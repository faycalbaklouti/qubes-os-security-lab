# Responses to council RESUBMIT-CODE-dlc-w2-83, round 1 (plan)

Author: anthropic/claude-opus-5-5. Round result: incomplete (GPT 6.3 Astra valid; Gemini 4 Neon and Gemini 4 Carbon
timed out after 900 s with no review, so they count as not done). Round 2 runs on the revised plan.
`git diff --shortstat origin/main...HEAD` of the revision before this round: 2 files changed, 21 insertions(+)
(head a4080c64, tree 5b0d4294); after: unchanged (no code change from this round).

## openai/gpt-6.3-astra

BLOCKING 1, skipped `appmenus_init()` side effect (`menu-items` from `default-menu-items`). Accepted as a check and a
documented difference; no code change (C3.8 (a) does not apply, nothing to fix in the owner).
- The difference is real but narrow. core-admin copies the disposable template's features to a new disposable, so it
  already has `menu-items` whenever its template has them, and then `appmenus_init()` changes nothing. Only when the
  disposable template has `default-menu-items` but no `menu-items` did the skipped run set the disposable's
  `menu-items`. On `main` that set also fires `domain-feature-set:menu-items`, so one more no-op update follows.
- Nothing reads an auto-cleanup disposable's own `menu-items`. `appmenus_create()` and `appicons_create()` return
  early for it. The app menu (qubes-desktop-linux-menu 1.2.11) never reads the feature; it shows such a disposable as
  a child of its template (`vm_manager.py`: `if self.vm.klass == "DispVM" and self.vm.auto_cleanup: self.parent_vm =
  self.vm.template`). It starts apps in it from the template's entries, because "freshly-minted DispVMs don't have
  their own .desktop files" (`desktop_file_manager.py`, `get_command_for_vm()`). qubes-desktop-linux-manager 4.3.26
  (`qubes_config`, `qui`) has no reference to `menu-items`.
- The current PR head (9428ee94) skips the same runs, so this is no change against what is already proposed.
- Live check added to the plan (second bare-metal run): a disposable template with `default-menu-items` and no
  `menu-items`; on `main` and on the revision, the disposable's `menu-items` while it runs, the appmenus journal lines,
  and the dom0 menu files of the disposable and of its template. The result goes into FACTS.md either way.

BLOCKING 2, journal counts don't prove the regression cases. Accepted; added to the second run, per arm:
"Failed to update/remove appmenus" journal lines and qubesd tracebacks; the menu files of a named disposable while it
exists and their removal after `qvm-remove`; an app qube's label change (icons re-tinted, menu files rewritten); a
TemplateVM clone (menu files created by `domain-clone-files`, rewritten on a label change); `qvm-sync-appmenus` run for
a running auto-cleanup disposable, and its stored files gone after the disposable is removed; and a full-screen capture
of the Qubes app menu open on the disposable template, on `main` and on the revision.

NON-BLOCKING:
- Guard before `guivm = vm.guivm`, exact predicate, one comment, nothing else touched: already so in the revision.
- Second test case with a stopped GUI qube checking `menu-update-pending-for`: rejected. The early return comes before
  both the call and the queueing, so a second case runs the same line again (C4.3: one test per behaviour the commit
  message names; no test that only reaches a guard). The live run covers the queue path implicitly: none of the
  disposables reaches `qvm-appmenus` at all.
- Timing: accepted. Request counts are the primary result in FACTS.md. A time is given only from a separate startup
  measurement (time until the command's output, interleaved blocks of runs on `main` and the revision, one warm-up per
  block, every value and the median listed); if the ranges overlap, FACTS.md says so and the prose step may drop it.
- "same condition in six places": fixed in PLAN.md ("one helper, called by five handlers").
- "up to three times" wording, "GUI qube", "saves nothing", "negligible", "including future callers", "conflict goes
  away": fixed in PLAN.md. The merge with #81 was checked on the revised tree: `git merge-tree --write-tree` of
  a4080c64 and #81's head is clean (before: a conflict in `create_on_disk()`).
- "GUI qube" and "AppVMs": accepted. The Qubes glossary terms are "interface qube" (for GuiVM, GUI domain) and
  "app qube" (DOCS.md section 6, [GL]); PLAN.md now uses them, and FACTS.md passes them to the prose step. Code
  identifiers and quoted log lines ("GUI VM for '%s' ...") stay as they are.
- "The open PR (head 9428ee94) solves it" and "Chosen: B (recorded after the council round)": rejected for PLAN.md,
  which is the internal planning record the council skill asks for. The PR text is regenerated later from FACTS.md
  and the final diff (D1.1, D2.9).

CHOICE agreed: B.
