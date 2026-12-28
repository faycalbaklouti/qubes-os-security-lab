# Independent Cross-Family Prose Review: W8-1-01 (`QubesOS/qubes-desktop-linux-xfce4-xfwm4` `[sec:mid]`)

- Reviewer model: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, cross-family against Claude Sonnet 5.5 prose author)
- Date: 2026-12-28
- Reviewed files (read-only):
  - `/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab/prose/issue-title.txt`
  - `/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab/prose/issue-body.md`
  - `/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab/prose/pr-title.txt`
  - `/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab/prose/pr-body.md`
  - `/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab/prose/README.md`
- **VERDICT: APPROVE**

## Blocking Issues

None. All factual claims, SHAs, binary hashes, inline C snippets, quoted ASan/RPM/live logs, upstream Xfce 4.20/4.21 status, model provenance disclosures, scrubbing rules, formatting/structure gates, `style-check`, and `render_md.py --check` passed independent verification.

## Verified Accurate Checks

### 1. Commit SHAs, Tree Hash, Binary Hashes, and Patch Metadata
Verified directly against `/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab/repo`, `SUMMARY.md`, `review-gemini-neon.md`, `live-qubes-4.3.2.log`, and computed SHA256 digests:

- Package base (`origin/main`): `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f` (`git rev-parse origin/main`).
- Reviewed commit (`HEAD`): `c435b1de821be13b4ec0bff69b2350dd38ee184b` (unsigned, 1 commit ahead of `origin/main`, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` or `Signed-off-by`).
- Reviewed tree (`HEAD^{tree}`): `55f4f0307bab89cf917fbbfc229852f66d25edf0`.
- Patched Fedora 41 RPM binary (`xfwm4-patched-fc41`): `34e9e2ec2f0f4fad6ce5df851ab29ea89a14c5d0c1c1ef26fffae546940c1308` (matches `xfwm4-fc41.sha256`, `out/patched-rpm-install.txt`, and `live-qubes-4.3.2.log`).
- Unpatched Fedora 41 RPM binary (`xfwm4-base-fc41`): `1e00d3e22b632cbd0135c01d0ba6c8eef192431ea129cc7d17e865808dea7d97`.
- Stock dom0 `/usr/bin/xfwm4` before live run: `1b6a0c94feaeb5984281c92924ffc77c873dde2e347f7e814a62ba38abc38161` (`live-qubes-4.3.2.log`).
- Quilt patch (`repo/0010-Fix-use-after-free-in-Alt-Tab-window-cycling.patch`): `ec64a27c752acc0f64284808220ce380ce30df9aaa811d375f181efc3dc4420b` (90 lines; C diff: `src/tabwin.c` +9, `src/cycle.c` +7, 0 deletions).
- Exported commit (`patches/0001-Fix-use-after-free-in-Alt-Tab-window-cycling.patch`): `56ebd979f40d381f9188773b5f9a237653862b4144af1db4a113b332d2b1507a` (`git am` on `origin/main` reproduces tree `55f4f0307bab89cf917fbbfc229852f66d25edf0`).
- 4.20.0 patch variant (`work/0010-4.20.0-variant.diff`): `5f8f36ce77d86c0d02fe4a3b0768cc40866f344d394bf730ad51ca469cb1f6d8` (+15, -0 lines).
- Open competing PRs in `QubesOS/qubes-desktop-linux-xfce4-xfwm4`: `#26` (head `5b83a37c4dee`) and `#27` (head `e31015e297c7`), both explicitly linked with `owner/repo#N`; 6-order `--fuzz=0` application check and `release4.3` cherry-pick check confirmed in `PROSE-W8-1-01-XFWM4-ALTTAB-20261228/out.jsonl`.

### 2. Four Sub-Defects, Source Snippets, Upstream Xfce Status, and External Links
Verified against the unpatched `xfwm4-4.18.0.tar.bz2` tarball, local `qubes-gui-daemon` `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6`, `triage-w8-1-neon.json`, `SUMMARY.md`, `review-gemini-neon.md`, and live HTTP checks:

- All four sub-defect mechanisms and exact line numbers match unpatched `xfwm4-4.18.0`:
  1. Icon loop reads freed `GList` node after `g_list_delete_link()` (`tabwin.c:1002` -> `g_list_next()` at `tabwin.c:996`; fixed upstream in 4.20.0 via commit `ce9f6e1187867c4fbb7935e08a9ab4d9d8dea8c3` / MR 148 / issue 762, present in 4.19.1 and 4.20.0, absent in 4.18.0).
  2. `tabwin->selected` dangles after removing the sole window and is read by `tabwinGetSelected()` (`tabwin.c:1007` -> `tabwin.c:956`; unfixed in 4.20.0 and upstream master/4.21.0; matches crash site of `xfce/xfwm4#902` in `clientCycleUpdateWireframe()` via `clientCycleEventFilter()`).
  3. `tabwin_widget->hovered` dangles after `gtk_container_remove()` destroys the button and is passed to `gtk_widget_grab_focus()` / `g_object_get_data()` at `tabwin.c:1297-1298` on next click (unfixed upstream).
  4. `clientCycle()` holds raw `Client *c` across `clientCycleFlushEventFilter()` (`cycle.c:545-564`, `gtk_main()` at `cycle.c:555`), which lets `UnmapNotify`/`DestroyNotify` free `c` before `clientCycleActivate()` reads `c->screen_info` at `cycle.c:202` (unfixed upstream; zero-race wait over bare desktop).
- Both inline C code snippets in `issue-body.md` (`src/tabwin.c#L978-L1007` and `src/cycle.c#L545-L564` at `3967f5f5c73944f59cdf4ab7ad95123999b7cd7f`) match `xfwm4-4.18.0.tar.bz2` byte-for-byte.
- Both `qubes-gui-daemon` links at `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6` match `gui-daemon/xside.c` exactly: `L3911` (`XWithdrawWindow`) and `L3339` (`XDestroyWindow`), honestly qualified as read from source and not run.
- `QubesOS/qubes-issues#6152` is referenced accurately as `Related to` (not `Fixes`), with the 5-frame coredump top of stack (`#0` `0x00007429f83c9f23 g_list_last` through `#4` `0x00005d78753e4c02 xfwm4_event_filter`) matching `x8k2`'s comment verbatim and honestly stating the reporter's trigger is unknown.
- All 10 non-placeholder external URLs across the three Markdown files returned HTTP 200 on live verification.

### 3. Verbatim Logs, Scenario Matrix, Fresh Rerun, and Live Qubes OS 4.3.2 Observations
- ASan trace (`flush_over_root`, PID 350, `0x51c00000b880`, 1704-byte region, `cycle.c:202` / `client.c:1560` / `events.c:1271` / `cycle.c:555` / `client.c:1801`) and test output (`4 failures` of `19 checks`) match `out/base-asan-flush_over_root-{xfwm4,test}.log` verbatim, with omitted GLib/GDK/runtime frames noted plainly.
- Unpatched RPM results (`single_last_unmap` SIGSEGV `139` at `0x14a3e` -> `clientCycleEventFilter` / inlined `clientCycleUpdateWireframe`; `flush_over_root` SIGSEGV `139` at `0x559` with `addr2line`-verified chain `g_list_last` <- `clientGetTransientFor` <- `clientCycleFocusAndRaise` <- `clientCycle` <- `handleKeyPress` <- `xfwm4_event_filter`; `hovered_destroy` logging `Gtk-CRITICAL` and `GLib-GObject-CRITICAL`) match `out/matrix-base-rpm.txt`, `out/base-rpm-hovered_destroy-xfwm4.log`, `out/base-rpm-trace-*-xfwm4.log`, and direct `addr2line -f -i -e` checks on `rpm-debug-base`.
- All 13 scenario check counts (`20`, `20`, `25`, `20`, `20`, `15`, `25`, `20`, `17`, `18`, `17`, `17`, `20`), all 8 patched rounds (`patched-asan`, `patched-asan-r2..r4`, `patched-rpm`, `patched-rpm-r2..r4`: 13/13 clean each = 104 clean runs), mutant arms (`m1`–`m4`, `ub`), and 4.20.0 arms (`u420-base`, `u420-fixed`) match `out/matrix-*.txt` and `out/patched-asan-*-test.log`.
- `README.md`'s fresh Fedora 41 container rerun claim (`How to rerun`, `FIX=./0010-Fix-use-after-free-in-Alt-Tab-window-cycling.patch`, matching `out/base-asan-binaries.txt` `a41af110...` and `out/patched-asan-binaries.txt` `e2db868b...`, 8 UAF on base, 13 clean on patched) was verified directly in `PROSE-W8-1-01-XFWM4-ALTTAB-20261228/out.jsonl` (`bash_27`, `bash_31`, lines 21661, 22361, 26862; temp `prose-repro` cleaned up).
- Live Qubes OS 4.3.2 dom0 observations match `live-qubes-4.3.2.log` accurately:
  - `Qubes release 4.3.2 (R4.3)`, `xfwm4-4.18.0-4.fc41.x86_64`, `qubes-gui-dom0-4.3.18-1.fc41.x86_64`, patched binary `34e9e2ec2f0f...`, screensaver inactive, `OPEN_VAULT_WIDS=69206546 69206551`, `TABWIN_XFWM4_WINDOWS_DURING_HOLD=4`, `NORMAL_ALTTAB_BEFORE=69206551` -> `AFTER=69206546`, `NORMAL_ALTTAB_SWITCH_OK=YES`, PID `176263` survived both mid-cycle and last-window closes with 0 GLib/GTK criticals, stock xfwm4 restored, and honestly stating the unpatched binary was not run/crashed on live dom0.
  - Internal prefixes (`W811-LIVE-A`/`B`, `/tmp/xfwm4-w811-patched`, `xfwm4-w811-patched`) are cleanly scrubbed in the quoted excerpts (`LIVE-A`/`B`, `/tmp/xfwm4-patched`, `xfwm4-patched`) and explicitly annotated right below the code block.
  - `DOM0_KSM=0` is recorded in `live-qubes-4.3.2.log` and intentionally omitted from the Markdown prose and folded excerpts in accordance with `qubes-description-quality` D2.5 / D6 #8 and `style_check.py` (which fails on `KSM` outside timing or memory claims).

### 4. Exact Model Provenance Across All Five Lane Transcripts
Verified turn-by-turn across all five lane `out.jsonl` files:

- `HUNT-W8-1-X11-XFCE-DOM0-UAF-20261228`: `ai-gateway/gemini/gemini-4-carbon` only (58 `toolUse` + 1 `stop`, 0 errors, 0 subagents).
- `TRIAGE-W8-1-NEON-20261228`: `ai-gateway/gemini/gemini-4-neon` only (44 `toolUse` + 1 `stop`, 0 errors, 0 subagents).
- `FIX-W8-1-01-XFWM4-ALTTAB-UAF-20261228`: `ai-gateway-anthropic/claude-sonnet-5-6` and `anthropic/claude-sonnet-5-6` failed with HTTP 503 (0 output); `ai-gateway-anthropic/claude-sonnet-5-5` performed all work (149 `toolUse` + 1 `stop`, 0 errors); spawned 1 child task `st_01a2bcc5` on `openai/gpt-6.3-astra` (1 round, `VERDICT: ship`, `DELETE: none`).
- `REV-W8-1-01-NEON-20261228`: `ai-gateway/gemini/gemini-4-neon` only (19 `toolUse` + 2 `stop`, 0 errors, 0 subagents).
- `PROSE-W8-1-01-XFWM4-ALTTAB-20261228`: `ai-gateway-anthropic/claude-sonnet-5-6` completed 1 turn (`todo`, `read` x3, `eval` — reading skills/files and planning only, writing no prose), then both `claude-sonnet-5-6` routes failed with HTTP 503; `ai-gateway-anthropic/claude-sonnet-5-5` wrote all 5 prose files and ran all checks (99 `toolUse` + 1 `stop`, 0 errors, 0 subagents).

All disclosures in `issue-body.md`, `pr-body.md`, and `README.md` (including the fallback footnote in `README.md`'s `Models used` fold) match these transcripts accurately.

### 5. Scrubbing, Structure, Placeholders, `style-check`, and `render_md.py --check`
- Prohibition scan across all 5 files (`issue-title.txt`, `issue-body.md`, `pr-title.txt`, `pr-body.md`, `README.md`):
  - 0 internal IDs (`W8-1-01`, `W811`, `W7-1`, `W5-1`, `/srv/`, `/tmp/deep-races`)
  - 0 lab hostnames (`build-host`, `test-host`, `perf2bm`, `perf3bm`, `amd1bm`, `e2e1`)
  - 0 KSM mentions in Markdown
  - 0 banned phrases / chatbot vocabulary / helpdesk openers or closers / `"shape review"` phrasing
  - 0 em/en dashes, 0 bold-headed bullets, 0 semicolons outside code, 0 non-ASCII characters
  - Model names appear only in the disclosure trailers, `README.md`'s `Models used` fold, and the `review-gemini-neon.md` filename in `Files in this proof folder`
- Structure & titles:
  - `issue-title.txt`: `A qube closing its window during Alt+Tab can make dom0's xfwm4 use freed memory [sec:mid]` (symptom-based, no `component:` prefix, 79 chars before tag).
  - `issue-body.md`: exact 6 official `QubesOS/qubes-issues` headings in order; `### Brief summary` is 3 sentences / 57 words with all four security grounds and honest scope limits; helper scripts linked directly with `PROOF_COMMIT_SHA`.
  - `pr-title.txt`: `Fix use-after-free in Alt+Tab window cycling [sec:mid]` (matches commit subject + `[sec:mid]`, 44 chars before tag).
  - `pr-body.md`: 4 plain visible paragraphs (230 words before first `<details>`, 0 headings, 0 bare testing narration), immediately followed by `<details><summary><strong>Testing and verification</strong></summary>`, then 4 lower-priority plain `<details>` decisive-trace folds, then `Fixes QubesOS/qubes-issues#ISSUE_NUM`, `Related to QubesOS/qubes-issues#6152`, and the one-sentence disclosure.
- Placeholders consistent across all files:
  - `PROOF_COMMIT_SHA`: 4 occurrences in `issue-body.md` (3 script links + proof tree link), 1 in `pr-body.md` (proof tree link), 0 in `README.md`.
  - `ISSUE_NUM`: 0 in `issue-body.md`, 1 in `pr-body.md`, 2 in `README.md` (link text + URL).
  - `PR_NUM`: 1 in `issue-body.md`, 0 in `pr-body.md`, 2 in `README.md` (link text + URL).
- Independent `/root/.omo/agent/skills/qubes-description-quality/tools/style-check`:
  - `issue-body.md` (`--kind issue --repo QubesOS/qubes-issues --title "<issue-title.txt>"`): `result: 0 failures, 0 warnings` (exit 0; 748 visible words).
  - `pr-body.md` (`--kind pr-body --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4 --title "<pr-title.txt>"`): `result: 0 failures, 0 warnings` (exit 0; 284 visible words).
  - `README.md` (`--kind issue --repo faycalbaklouti/qubes-os-security-lab`): `result: 0 failures, 0 warnings` (exit 0; 2270 visible words).
- Independent `python3 /srv/lanes/tools/render_md.py --check`:
  - `issue-body.md`: `0 errors, 0 warnings` (exit 0).
  - `pr-body.md`: `0 errors, 0 warnings` (exit 0).
  - `README.md`: `0 errors, 0 warnings` (exit 0).

## Publisher Checklist Before Pushing/Posting (Non-Blocking)

1. **Add this prose review to the model disclosures at publish time:** Because `PROSE-W8-1-01-XFWM4-ALTTAB-20261228` finished before this review ran, `README.md`'s `Per-step model table` and the closing disclosure sentences do not yet mention Gemini 4 Neon's text review. When publishing, add `| Review of the issue, pull request and proof text | Gemini 4 Neon |` to `README.md` (and `review-prose-neon.md` under `Files in this proof folder` if archived there) and update the closing disclosure sentences on `pr-body.md`, `README.md`, and `issue-body.md` to record that Gemini 4 Neon reviewed the text (re-running `style-check` to confirm `0 failures, 0 warnings`).
2. **Scrub internal tokens when copying companion artifacts into the public proof folder:** `live-qubes-4.3.2.log` contains `W811-LIVE-A`, `W811-LIVE-B`, `xfwm4-w811-patched`, and `LIVE_W8_1_01_COMPLETE`, and `review-gemini-neon.md` contains `W8-1-01`, `W7-1-02`, `w7-1-02`, and `/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab/repo`. Scrub those tokens/paths when copying both files into `proofs/QubesOS__qubes-desktop-linux-xfce4-xfwm4__alt-tab-cycle-uaf-20261228/`, and place `0001-...patch`, `0010-...patch`, `0010-4.20.0-variant.diff`, and `mutants/` at the proof-folder paths documented in `README.md`.
3. **Substitute all placeholders and use the official GraphQL template:** Replace `PROOF_COMMIT_SHA`, `ISSUE_NUM`, and `PR_NUM` across the three Markdown files, sign commit `c435b1de...` verifying the signed tree stays `55f4f0307bab89cf917fbbfc229852f66d25edf0`, and file the issue via GraphQL `createIssue` with `issueTemplate: "Bug report (Markdown template)"` and `issueTypeId: "IT_kwDOAJvXVc4AEsbi"` (`Bug`) to match `[sec:mid]`.
4. **Minor phrasing note (optional):** In `hovered_destroy`, the two logged criticals are one `Gtk-CRITICAL` (`gtk_widget_grab_focus`) and one `GLib-GObject-CRITICAL` (`g_object_get_data`); `pr-body.md` and `README.md` quote both lines verbatim, while the summary tables shorthand them as "two GTK criticals" / "2 GTK criticals", which is clear in context and non-blocking.
