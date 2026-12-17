# REBASE-GUI-DAEMON-201-20261217: lane notes

Lane host aws2 (qubes-lab-aws2). Writer: Claude Opus 5.5 (family.note: "Fable unavailable at start (state=up writer=anthropic/claude-opus-5-5)"; lane.conf `anthropic/claude-opus-5-5 max`). Transcript: /srv/lanes/REBASE-GUI-DAEMON-201-20261217/out.jsonl on aws2.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-17T15:21Z
guide read: qubes-gui-daemon (qubes-code-quality/references/repos/qubes-gui-daemon.md) 2026-12-17T15:21Z
rules read: JUDGE-QUEUE/README.md, the earlier rework records of #201 (RESUBMIT-V3-gui-daemon-2/PR-201) and #193's last proof (REV-193-MARMAREK-A2, run 7) 2026-12-17T15:26Z

## State read (GitHub REST, unauthenticated read-only: the GitHub SDK had no token on aws2 or the lab host)

- 2026-12-17T15:25Z: #201 open, head 3ff5bfcc27134a9ae412d931b5135a3663c1c278 on base 4d8c2519, `mergeable: false`, `mergeable_state: dirty`; no comment, review, review comment or label; the timeline after 16 Dec has only our own force-push and rename. Nobody asked for anything, so there is no reply.
- #193 merged by marmarek 2026-12-17T13:55:01Z as a fast-forward: `main` = #193's head cd07eadd039f2108985020fb8c28769a92d650f3, tree 04b30a80 (the tree its run 7 tested).
- #194 (besendorf, `kscreenlocker_greet` in the same default list) is open and unmerged.
- Duplicate check: GitHub search `xfce4-screensaver is:pr org:QubesOS` and `screensaver repo:QubesOS/qubes-gui-daemon is:pr` find only #201, #194, our qubes-desktop-linux-xfce4#39 and closed or merged older items. JUDGE-QUEUE holds for #201 only done (IF9, RESUBMIT-V3-gui-daemon-2-PR-201) and held (SEC-KIND-SWEEP, TIGHTEN-POSTS) items; none is about the conflict.
- QubesOS/qubes-issues#10465: no new activity since 2026-01-23 apart from our cross-references.

## Conflict and resolution

`git rebase origin/main`: commit 1 applies unchanged; commit 2 conflicts in one hunk of `handle_map()`, where `main` calls `map_vm_window()` and the PR had a bare `XMapWindow()` after its restack block. Resolved to the PR's block followed by `main`'s `map_vm_window()` call (option A of PLAN.md). The added and removed lines of commit 2 are byte for byte the PR's; only the context line differs. Messages and author dates kept.

Owner note (C1.2):
1. Owner: `handle_map()` maps a VM window and is the only caller of `restack_windows()`, which decides where an override-redirect window goes relative to keep-on-top windows; `parse_cmdline()` owns the default screensaver list.
2. Existing helpers reused: `map_vm_window()` (#193, records the MapRequest of a managed window), `should_keep_on_top()`.
3. Sibling entry point: `moveresize_vm_window()` maps again only a window that `validate_override_redirect()` just forced off override-redirect (`handle_configure_from_vm()` passes the current flag), so it never maps an override-redirect window.
4. Places this patch changes: `restack_windows()`, `handle_map()`, `usage()`, `parse_cmdline()` (unchanged from the PR).

Duplication counts (C3.7), base `main` → branch: `map_vm_window(g, vm_window)` 2 → 2; `XMapWindow(g->display, vm_window->local_winid)` 1 → 1 (inside `map_vm_window()`); `map_request_pending = true` 1 → 1; `restack_windows(g, vm_window)` 1 → 1; `XRaiseWindow(` 1 → 1. The functions #193 changed are unchanged on the branch (`validate_override_redirect()`, `process_xevent_mapnotify()`, `handle_unmap()`, `map_vm_window()`, `moveresize_vm_window()`; same text hash); `gui-daemon/xside.h` untouched.

Size (C3.1, shape-check WARN): 34 changed non-test lines, the PR's size since 13 Dec: 13 comment lines, 6 to move the existing raise before the map, 6 for the default name and its `--help` text (the man page's source), 9 for the whole-stack search and the `assert()` turned into a condition. No smaller change fixes both causes; commit 1 alone leaves the remap case (this lane's commit-1 arm and the 15 Dec stacking run).

Tests (C4.1, C4.7): the repository has no C test harness and the change touches no Python, so there is no test commit. The guide's checks ran on `main`, commit 1 and the branch (below).

## Council

- Round 1, plan, GPT 6.3 Astra (actual gpt-6.3-astra): choice A, 3 blocking points about the test plan and invariant 8, 9 non-blocking points; all answered in round-1/RESPONSES.md (accepted: commit-1 arm, narrowed invariant, visible screenshot pair; NB6 accepted in part with the reason). `git diff --shortstat` before and after the round: 1 file changed, 18 insertions(+), 16 deletions(-) (no code changed by the round).
- Round 2, shape, on tree 972b95cfc5d430a80ad695a7662a637d977c19b9, GPT 6.3 Astra (actual gpt-6.3-astra): VERDICT ship, BLOCKING none, 6 non-blocking notes (all agreements; the redundant `current_pos != -1` kept, as the critic suggested). RESPONSES.md and TREE in the round folder. shortstat unchanged (1 file, 18+ 16-).

## Builds and checks (aws2, Fedora 41 container `localhost/rb201-f41` = rcgd-f41b plus `dnf builddep` of `main`'s spec, black, ASan/UBSan runtimes, the Python modules the mic test imports)

| Tree | `make all BACKEND_VMM=xen` (-Werror) | black -l80 | mic unit tests | ASan+UBSan qubes-guid |
|---|---|---|---|---|
| `main` cd07eadd (tree 04b30a80) | exit 0, 13 compiler calls, 0 warnings | clean | 9 OK | builds; `--help` and a run without a qube: 0 sanitizer errors |
| commit 1 dbff4447 (tree 87bacb1d) | exit 0, 13 calls, 0 warnings | clean | 9 OK | same |
| branch 880c3b05 (tree 972b95cf) | exit 0, 13 calls, 0 warnings | clean | 9 OK | same |

The sanitizer build needs `-Wno-error=stringop-truncation` on all three trees: with ASan, GCC warns about `strncpy(g->config_path, optarg, sizeof(g->config_path))` in `parse_cmdline_config_path()`, an unchanged line whose next two lines terminate the string and exit on truncation (false positive; tracker note 1). LeakSanitizer reports the same 11-byte libconfig allocation on the error exit of all three trees (tracker note 2). RPMs of the three trees were built from the spec as shipped (`rpmbuild`, release tags rbmain, rbc1, rb201); rpmbuild's only warnings are the missing `%changelog` date and the existing absolute symlink of qubes.WindowIconUpdater, the same for all three.

The guest test program of #193 (`t42_guest_icccm`) was rebuilt from its published source (sha256 0dd7516f) in the same container: the binary's SHA-256 is 11969d92, the same as run 7's.

Mechanical checks: `style-check --kind commit-msg` on both commits: 0 failures, 0 warnings (two `[low]` INFO notes on passive voice in commit 2's unchanged message). `style-check --kind shape`: 0 failures, 1 WARN (size, reason above).

## End-to-end run (perf2bm, bare-metal Qubes OS 4.3.2, boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8, KSM off)

- t201r.sh deployed 15:56Z and queued in `flock` behind the openQA lane's second pass; it took LOCK and LOCK.display at 16:09:51Z. SWAP.log START 16:09:57Z, swaps rbmain 16:10:21Z, rbc1 16:16:04Z, rb201 16:17:41Z, rbmain 16:23:23Z, stock 16:25:01Z, SWAP END 16:25:10Z (rpm -V clean, header SHA-256 = the recorded stock RPMs), END 16:25:19Z (throwaway qube e2e-rb201 removed), CLEANUP 16:34:03Z (/root/e2e/RB201 removed after the copy). The locks went to the openQA lane's third pass at 16:25:19Z; no process of this run kept a lock.
- Before the run the session was locked by xfce4-screensaver (idle); the run unlocked it with `loginctl unlock-session 1` and left it unlocked, with all settings restored (screensaver theme reset to its default, do-not-disturb reset, X screensaver 600/300, DPMS 600/0/900 enabled).
- I meant to add an `rpm -V` before-line, a lock fallback and a qubesd wait to the queued script, but the lock freed before I redeployed it. None was needed: `loginctl lock-session` locked every time, qubesd answered, the installed set matched the stock RPMs by header SHA-256 at the start and `rpm -V` of the five packages was clean on stock (read-only check at about 16:09Z).
- Running binaries (sha256 of /proc/<pid>/exe of the qubes-guid that qvm-start-daemon started): main 9d883faf (both arms), commit 1 c84dc0d1, branch 152af36b; stock dbc92861.

| Build | Blank: popup above / mapped | Frames with popup | Floaters: above / mapped | Frames with popup | Unlocked: top-most / mapped |
|---|---|---|---|---|---|
| main | 15,040 / 15,040 | 143 / 5,270 | 14,281 / 14,281 | 431 / 5,459 | 4,052 / 4,052 |
| commit 1 | 6,486 / 15,001 | 95 / 7,041 | 6,401 / 13,394 | 247 / 5,785 | 3,808 / 3,808 |
| branch | 0 / 18,209 | 0 / 4,628 | 0 / 14,167 | 0 / 7,281 | 3,764 / 3,764 |
| main again | 12,797 / 12,797 | 166 / 6,829 | 11,942 / 11,942 | 568 / 7,688 | 3,904 / 3,904 |

- No qube popup was ever found inside another top-level window (29 checks per locked case, 5 per unlocked).
- #193 checks, main and branch identical: withdraw 5/5, remap managed 5/5, OR at once and after 1.5 s popup 5/5 each, minimized 0/5, race 0/105, reuse managed 5 and 5, quick managed 5 then popup 5, must-keep 13 PASS 0 FAIL plus quick managed 5/5. Same as run 7 of #193's proof (tree 04b30a80 = main).
- Frames show the popup less often than the samples on the lock screen (main blank: 143 frames vs 100% of mapped samples). Not investigated; it doesn't change the result, since the branch has 0 in both.
- Screenshot pair checked by eye: main frame 80 of the floaters run (magenta popup with the red qube border over the black lock screen, two floaters visible); branch sample frame 900 (lock screen only, two floaters). The unlocked frames show the stock dom0 desktop, panel and popup, no qube names.

## Proof README

`proof-for-publish/QubesOS__qubes-gui-daemon__201-rebase/README.md`, written by Claude Opus 5.5 (this lane). style-check `--kind issue`: 0 failures, 2 warnings: `models-line` (the checker's body rule; this is the proof page, where the per-step model list belongs) and S6 long_sentence on that model line (a list of steps; kept as one line so the checker reads it). render_md `--check`: 0 errors, 0 warnings; the desktop and phone renders were checked by eye (tables fit, images show). The evidence check of the publish step finds all 20 relative links present in the lab-host copy. A scan against the private denylist of lab names finds no match in the folder; the qube name is the role name `test-qube`.

## PR body

- Fact sheet FACTS.md, written after the shape review said ship, from the final diff, the run log and the proof README.
- Draft by prose_writer.py (clean context, writer card, model claude-opus-5-5) with three merged gui-daemon PR bodies as examples. Two edits by this lane before the council: the opening frame `On Qubes OS 4.3,` moved after the main clause (T1), and the closing line given its required `Written with AI assistance:` start with a comma instead of the semicolon.
- Council REBASE-GUI-DAEMON-201-20261217-body round 1 (prose, cut-only and reader, GPT 6.3 Astra): clean, 11 cuts, the reader restated the lead. body.md = the cut text with three edits recorded in round-1/RESPONSES.md (cut 7 restored to the untested-notifications clause, cut 8 restored to "on real hardware", the #194 sentence that the reader skimmed deleted).
- style-check `--kind pr-body --title "Keep qube popups below the xfce4-screensaver lock screen [bug:mid]"` on body.md: 0 failures, 1 warning (S6 long_sentence on the disclosure line, which must stay one sentence). 217 visible words; the old body had 252.
- D6 table: 1 yes (one WARN, reason above); 2 yes; 3 yes (sentence 1 names no file, function or variable); 4 yes (the one visible testing clause is the untested-notifications case D2.3 allows); 5 yes; 6 yes (bold Testing fold, then one plain fold); 7 yes; 8 yes (no lab names; model names only in the disclosure); 9 yes (every number is on the proof page); 10 yes (no security claim); 11 yes (title unchanged, tag last); 12 yes (Related to line, then the disclosure naming the writers and the cross-family reviewer, matching the proof page's model line); 13 yes (no maintainer text exists on #201); 14 yes.
- The body replaces the live one because the live one no longer matches the branch: it says the PR overlaps #193 (now merged) and that both runs used the PR's original tree.
