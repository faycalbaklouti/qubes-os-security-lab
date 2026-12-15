# Internal handoff for Fable 5.2 writer: QubesOS/qubes-gui-daemon#193

Written by: `ai-gateway/gemini/gemini-4-neon` (internal lane note only, after `anthropic/claude-fable-5-2` hit Anthropic out-of-credit at `2026-12-14T15:05Z` and the retry engine switched this session to Gemini). Not submitted text and not user-facing documentation.

## Completed by `anthropic/claude-fable-5-2` before fallback

- `DECISION.md` (decision: **rewrite**) and `PLAN.md` in this folder and on `aws:/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-gui-daemon/PR-193/`.
- Council plan round 1 (`RESUBMIT-gui-daemon-193/round-1`) finished with 3 valid critics (`openai/gpt-6.3-astra`, `ai-gateway/gemini/gemini-4-neon`, `anthropic/claude-opus-5-5`); synced to `aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-gui-daemon-193/round-1/`. Result: `blocking` (10 blocking points).
- No edits made to `qubes-gui-daemon` yet; `wt-193` on `aws2` is clean at `origin/main` (`4d8c2519ec70`).

## Points from council round 1 for the Fable 5.2 writer to resolve

Read all three round-1 critiques under `COUNCIL/RESUBMIT-gui-daemon-193/round-1/` before writing `round-1/RESPONSES.md` and revising `PLAN.md`:

1. **No fallback to Option C (all 3 critics, blocking):** Drop the fallback from Option B to Option C. Keep the B.1-only build solely as a comparison build to measure the race hit count, not as a gate on whether B.2 ships.
2. **Do not call `moveresize_vm_window(g, vm_window, true)` from `process_xevent_reparent()` (GPT and Gemini, blocking):** `moveresize_vm_window()` queries `_NET_FRAME_EXTENTS` and calls `XMoveResizeWindow()` before clearing `CWOverrideRedirect` (and even when `vm_window->is_mapped` is 0). Clear `vm_window->override_redirect` and apply only the conditional unmap, `CWOverrideRedirect` update, and conditional remap directly in `process_xevent_reparent()` (matching `handle_map()` / `handle_dock()`), or share a geometry-free attribute-clearing helper. Decide and answer Opus's non-blocking suggestion to call `validate_override_redirect()` in `process_xevent_reparent()` vs writing the frame check directly.
3. **Prevention vs reactive repair during the `ReparentNotify` lag (GPT blocking; Opus and Gemini non-blocking):** GPT preferred starting from a trimmed Option A so `handle_map()` never grants `override_redirect` while a managed map is unresolved, whereas Opus and Gemini both chose Option B (with direct attribute clear in B.2). Decide on evidence of maintainers' norms, scope the guarantee honestly (no "any order of events" or "one main-loop iteration" overclaim; note `ReparentNotify` can trail queued events and automatic re-framing after the follow-up `MapRequest` depends on the WM and is verified on xfwm4), and measure whether the title bar/border stays visible throughout the race transition.
4. **Verification plan gaps (all 3 critics, blocking):**
   - Run an explicit trial count in the hundreds for the map/unmap race on `main`, B.1-only (comparison), B, and reverted `main`, with `qubes-guid` verbose logging (`-v -v` or `vm.debug`) to count how often B.2 fires on B (so B's 0-hit result is distinguished from the race never firing).
   - Verify the actual frame-covering symptom with `MSG_CONFIGURE`, post-B.2 `IsViewable` / parent / `override_redirect` / geometry on xfwm4, and capture visually inspected full-screen dom0 `:0` before/after PNG screenshots.
   - Run the full must-keep-working list before (`main`) and after (B), adding `xfwm4 --replace` and a fast unmap-then-remap-with-override-redirect case (noting the fail-closed behaviour change in the commit body). Use a small X11 client inside the qube (through normal `qubes-gui-agent`) for cases `xterm` does not cover.
   - Record KSM state (off on bare metal `perf2bm`), base package versions and repo (`current` / `security-testing`), and `rpm -V` rollback check.
   - Run `make all BACKEND_VMM=xen` (note: install `qubes-gui-common-devel` in `rcgd-f41` or build via `rpmbuild` with `dnf builddep` so `qubes-xorg-tray-defs.h` is present) and `black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon` on both `main` and branch (already confirmed clean on `origin/main`).
5. **Commit, files, and sibling PRs (non-blocking):**
   - Revert `gui-daemon/xside.h` and `x11_error_handler()` back to `main` (only `gui-daemon/xside.c` changes under Option B).
   - Single unsigned commit replacing `63761e0a605a`, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` trailer, `xside:` lowercase subject <= 60 chars, short why-body with `Fixes QubesOS/qubes-issues#11351`, American English.
   - Sibling PRs `#196` (`update_work_area`) and `#201` (`should_keep_on_top`/`restack_windows`/`handle_map`/`usage`/`parse_cmdline`) do not overlap `validate_override_redirect()` or `process_xevent_reparent()`.
   - Re-verify `fd57b24` wording (named `set_override_redirect()`, renamed in `678d5bd`) and drop `gui-daemon#155` as rationale.

## Remaining steps for the next Fable 5.2 lane

1. Write `round-1/RESPONSES.md`, revise `PLAN.md`, and run plan round 2 if needed until clean (or proceed per `qubes-submission-council`).
2. Implement the fix in `gui-daemon/xside.c` as Claude Fable 5.2, build with `make all BACKEND_VMM=xen` + RPMs, run `black -l80` on `qubesguidaemon`.
3. Run council `--kind patch` rounds until clean, then `--kind shape` on the exact final tree (`git rev-parse HEAD^{tree}` recorded).
4. Run the full 3-arm + regression live proof on bare-metal `perf2bm` (under `LOCK` + `LOCK.display`, logged in `/root/e2e/SWAP.log`, restored `rpm -V` clean, throwaway qubes removed).
5. Write `PR-193/FACTS.md` (for the Opus prose step; do not write PR body or proof `README.md` on Gemini), `push.md`, bundle, and queue `pr-revision` in `JUDGE-QUEUE/items/` (`not_before`: now, since #193 has no reviews/comments by others).
