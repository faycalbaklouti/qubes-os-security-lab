# RESUBMIT-CODE-desktop-linux-common-w2 lane notes

Lane host aws2 (boot_id f5499e3c-8777-430a-b19c-e05bdad32330), lab host aws (boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725).
Model of this session: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5). Lane configured for anthropic/claude-fable-5-2;
the writer gate fell back to Opus 5.5 at start (family.note: "writer model anthropic/claude-fable-5-2 -> anthropic/claude-opus-5-5 (writer gate)").
Per AGENTS.md (15 Dec), Opus 5.5 writes the code and is named as council.py --author.

skills loaded: 89ff5616@qubes-code-quality/SKILL.md f4e23140@qubes-description-quality/SKILL.md ce0062ea@clear-human-communication/SKILL.md c4bf7894@qubes-submission-council/SKILL.md 08767002@qubes-code-quality/references/repos/qubes-desktop-linux-common.md 6e00c431@qubes-code-quality/references/families/desktop-ui.md 2026-12-15T13:54:52Z
guide read: qubes-desktop-linux-common (references/repos/qubes-desktop-linux-common.md, family desktop-ui.md) 2026-12-15T13:54:52Z

Base: QubesOS/qubes-desktop-linux-common main 992d022cd39bc4523d67d62d52f2f4374b6ff0e1 (= merge base of both PRs, checked 2026-12-15T13:54:52Z).
PR #83 head 9428ee94454517e6479777f2d3780efd2c2e42fa; PR #84 head 4f6747816a511fc951525b961ac4b08a62550314.
GitHub snapshot taken_at 2026-12-15T13:08:50Z. Neither PR has a human comment or review (only codecov).

2026-12-15T14:33:47Z model route change: the retry engine moved this session from anthropic/claude-opus-5-5 to
ai-gateway-anthropic/claude-opus-5-5 (same model, other route) after the DECISION.md and PLAN.md files were written.

## Work log (Claude Opus 5.5)

### Owner notes and duplication counts (C1.2, C3.7)
- #83 Owner: `AppmenusExtension.update_appmenus(vm)`, the only function that asks the interface qube for a menu update;
  every handler ends in it. Reuse: the condition qvm-appmenus already uses (`vm.klass == 'DispVM' and vm.auto_cleanup`).
  Sibling handling: `update_appmenus()` already returns early for "no GUI VM" and queues for "GUI VM not running".
  Places this patch changes: `update_appmenus()` only.
  `vm.klass == 'DispVM' and vm.auto_cleanup`: 2 places on base (qubesappmenus appmenus_create, appicons_create), 3 on head
  (+ qubesappmenusext update_appmenus); reason: the extension runs in qubesd on qubes.vm objects, qvm-appmenus in the
  GUI qube on qubesadmin objects, so they can't share a helper. Old head 9428ee94: 2 + helper + 5 call sites.
- #84 Owner: `Appmenus.appicons_create()`, where entries become file paths. Reuse: the menu side
  (`_appmenus_create_onedir()`) already ignores such entries by comparing base names. Places this patch changes: the
  `expected_icons` comprehension only. Path-separator check on menu entries: 0 places on base, 1 on head.

### Size (C3.1, C6.4: no review asked for this, but nothing grew)
| PR | old head vs main | new head vs main |
|---|---|---|
| #83 | 2 files changed, 114 insertions(+), 6 deletions(-) (19 non-test lines, 101 test lines) | 2 files changed, 21 insertions(+) (3 non-test, 18 test) |
| #84 | 2 files changed, 95 insertions(+), 1 deletion(-) (5 non-test, 91 test) | 2 files changed, 23 insertions(+), 1 deletion(-) (3 non-test, 21 test) |

### Heads (unsigned, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>)
- #83 a4080c645a211f7b52dd8d6ebb5b78c8c47f6b87, tree 5b0d42945789148d7500caa5cc4458e8b6f18fda
- #84 bcf9e2ea38abb027bb86272ca89ca026f01a794c, tree 52088b05969a5af36fd4b2db765c9e58a4b3fb59

### Repository CI (checks:tests job, in a copy of registry.gitlab.com/qubesos/docker-images/qubesos-ci, Fedora 45, Python 3.15)
main 992d022c: pylint 10.00/10, 22 tests OK. Old heads: 24 tests OK each.
| arm | #83 | #84 |
|---|---|---|
| base + new test | FAILED (failures=1): test_000_appmenus_ext_auto_cleanup_dispvm_not_updated, "Expected 'mock' to not have been called. Called 1 times." | FAILED (failures=1): test_010_appicons_create_skips_paths (other qube's icon bytes changed) |
| revision | 23 tests OK, pylint 10.00/10 | 23 tests OK, pylint 10.00/10 |
| fix reverted, test kept | FAILED (failures=1), same message | FAILED (failures=1), same |
Logs: scratch/ci/ci-8{3,4}-{base,fix,reverted}.log (copied to the lane dir).

### style-check
- shape, old heads: #83 6 WARN (test-ratio 5.7, 3x same-stmt `if is_auto_cleanup_dispvm(vm):`, same-stmt `self.vm_tasks[vm.name].append(`, old-tests); #84 2 WARN (test-ratio 70.0, test-copy).
- shape, new heads: 0 failures, 0 warnings each.
- commit-msg, new messages: 0 failures, 0 warnings (first draft of #83 had S6 long sentence, #84 W12 possessive: both rewritten).

### Merge checks (git merge-tree --write-tree)
New #83 head vs #81 (fepitre): clean (old head: conflict in create_on_disk()). New #84 head vs #81: clean. #83 vs #84: clean.
No conflict with #76, #77, #78, #79, #80, #82.

### End-to-end run 1 (perf3bm, bare-metal Qubes OS 4.3.2, KSM off, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, 15:17:48-15:30:41 UTC)
Arms: signed stock 4.3.1, main 992d022c, #84 revision, #83 revision, main again; signed 4.3.1 restored, rpm -V clean,
throwaway qubes removed. Results in SUMMARY.md and FACTS.md. 10 qubesd tracebacks in the window: 4 groups, one per arm
at the same point, all "Start failed: Cannot connect to qrexec agent" of the replacement preloaded disposable, which my
script killed by unsetting preload-dispvm-max 2 s into its start ("Removing excess qube(s) from preloaded list because
local feature was deleted"); same in every arm, caused by the test's teardown, not by either change. Run 2 waits for
preload-dispvm-completed first.
The dom0 screen showed another lane's Xfce "Log out user" dialog and Windows test qube during all captures (already open
at the first capture, still open 15:37); not ours, left alone; the Thunar window with the icons is not covered.

### Out of scope, tracker note
TRACKER-NOTE-provides-network-handler.md (property-set:provides_network handler shadowed by the guivm handler's name).

### 2026-12-15T15:51:19Z #84 comment corrected before its patch round
"one with "/" would leave dstdir" overstated it (an entry like "sub/x.desktop" stays inside dstdir); now "could point
outside dstdir". New #84 head 589edd0c9a9d4c343fb64845aef84ec9ab672e40, tree 83b1580b4e2b50f0387707c051bbb80fdfc76054
(bcf9e2ea / 52088b05 superseded; its RPM kept as rpms/rcdlcw2pr84a-superseded on aws2). CI: revision 23 tests OK,
pylint 10.00/10; fix reverted: FAILED (failures=1) test_010; the test file is unchanged, so the base arm stands.
Shortstat unchanged: 2 files changed, 23 insertions(+), 1 deletion(-). Run 2 on perf3bm gained the #84 arms on this
tree (main, revision, main again) with full-screen captures.
Council: #83 plan round 2 and #84 plan round 1 wait for critic slots (48 critics running on aws2); both now run in
background sessions without a kill deadline (the first #84 round-1 process was killed by a one-hour watcher deadline
before any critic started; nothing was lost).
