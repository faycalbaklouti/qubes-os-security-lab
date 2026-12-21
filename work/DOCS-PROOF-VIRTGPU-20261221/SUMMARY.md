# DOCS-PROOF-VIRTGPU-20261221: summary

The proof page `proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime/README.md` now describes the current state of qubes-virtgpu-host main (`5b5ebc7c0740`, 21 December). Before, it described only `b81683f9b12d` (14 December). The 21 December harness results come first. The 14 December live Xen results follow with every number and verbatim block unchanged. Two stale statements were corrected. Three verifier logs were added byte for byte, so every 21 December number on the page appears in a linked file.

Base commit: `0427937585cb8b07dd75527f3b6eda2720b90cd3` (BASE.txt). `git diff --shortstat`: 4 files changed, 322 insertions(+), 22 deletions(-). Apply with `git apply docs.patch` on that base. Nothing was pushed, committed or posted.

## Files

| File | Change |
|---|---|
| `proofs/QubesOS__qubes-virtgpu-host__xen-grant-lifetime/README.md` | rewritten around the current state of main |
| `.../logs/5b5ebc7-harness.log` | new, byte-identical to the verifier's `harness/run.log` (`cmp`) |
| `.../logs/5b5ebc7-fd-limit.log` | new, byte-identical to the verifier's `harness/fdlimit.log` |
| `.../logs/5b5ebc7-shareable-blob.log` | new, byte-identical to the verifier's `harness/osh.log` |

No file was renamed, moved or deleted. The new log names have no `harness-` prefix, so the page's existing `harness-*.log` references still point at the 14 December logs.

## What changed in README.md

- The lead says what breaks, says that upstream `20d5660e3291` fixed the plain case, and names the three guest commands that still unmap a held ring page on main (unref, detach-backing, a second attach-backing). It also says the server isn't packaged and that the page stays tracker-only until a Xen preview package ships and a live two-domain run confirms the three commands.
- The status table lists both heads, the kind with its corrected reason, a permalink to the handlers on main, the upstream fix (noting that the three commands are still open) and our fix (not sent, targets `b81683f9b12d`).
- "What goes wrong" covers both heads. A three-row table shows what each guest command does to the guards. It also says why the ordinary Linux guest doesn't hit the path: the driver detaches before the unref.
- "Why it isn't a security issue yet" now rests only on packaging. It states the dom0 threat-model consequence once a preview ships.
- "Results on main, 21 December" has a three-row table, eight verbatim lines from the harness log, where it ran (KSM on, timing-independent) and what wasn't tested.
- "Results on `b81683f9b12d`, 14 December": the table and verbatim block are byte for byte as published. The rerun steps are folded with a summary line, and their text is word for word. One visible sentence says how the 21 December harness differs and that it isn't in the folder (the brief says "Keep exploit code out").
- "The fixes" explains why upstream's fix covers only the first of the prototype's three parts, and that the prototype no longer applies to main (`git apply --check` fails).
- "Two other defects on main" adds short notes for the verifier's leads 1 and 3 (release eventfds registered under a 16-bit epoll token, out of reach with the default open-file limit of 1024; and shareable guest blobs reaching `get_os_handle()`, where one `CREATE_BLOB` command made the server try a 2 GiB allocation). Both affect availability only, and no security impact was shown. It also says the three cross-domain bugs of the rutabaga_gfx page are still in the pinned fork `ec9b7409aa7b`, by the source.
- "Models used for each step" is a per-step table (the fold holds the full list) and keeps the one-sentence disclosure.

## Facts corrected, with sources

| Was (base page) | Now | Source |
|---|---|---|
| Project: main at `b81683f9b12d`, "unchanged on 18 December 2026" | audited at `b81683f9b12d`, checked again at `5b5ebc7c0740`, main on 21 December 2026 | R/UPSTREAM-DELTA-20261221T1030Z/SUMMARY.md (head `5b5ebc7c0740`) |
| Kind reason "no system can run this code" | "no Qubes OS package ships the server" | R/VERIFY-VIRTGPU-20261221/VERIFY.md: `c1a7709aeaa1` made the backend channel optional, so the frontend and server can run together on Xen by the source |
| "The published frontend can't drive the server either" | the frontend is no longer part of the reason; it never offers the channel, but since `c1a7709aeaa1` the server doesn't need it | VERIFY.md (lead 2 and the correction it asks for) |
| Bug on every ring attachment, no upstream fix | fixed upstream by `20d5660e3291` for the plain case; three guest commands still open | VERIFY.md and `logs/5b5ebc7-harness.log` (control exits 0; the three commands crash with SIGSEGV, or with reuse the reply lands in the unrelated page) |
| (absent) | the server README now announces the upcoming technical preview | UPSTREAM-DELTA SUMMARY, server README at `5b5ebc7c0740` |

One cell differs from VERIFY.md on purpose. VERIFY.md puts "new ring page stays 0" under the no-reuse run of the second attach-backing. `logs/5b5ebc7-harness.log` shows that line only in the reuse run, because the no-reuse run crashed first. The page follows the log.

## Not verified

- Package status: the page cites the 14 and 18 December package checks. No package check ran on 21 December. The server README at `5b5ebc7c0740` still says "This is NOT used in Qubes YET".
- The three residual commands were shown in a harness with a gntdev shim, not with real Xen grants, the real frontend or a guest kernel. The page says so ("harness-only", "Not tested").
- That the three commands work with both capset modes is by the source only, and the page says so.
- That the rutabaga_gfx fork `ec9b7409aa7b` still has the three cross-domain bugs is by the source only (VERIFY.md lead 3), and the page says so.

## Checks

- style-check (`--kind issue --repo faycalbaklouti/qubes-os-security-lab`) on README.md: 0 failures, 0 warnings, and 25 `[low]` INFO re-read prompts. All were read. Most flag base-page sentences or project terms used as names ("isn't packaged", "is affected"), and none hides an actor that matters. Length: 2108 visible words. That is information only, and the page is a proof page with two dated result sets.
- `render_md.py --check`: 0 errors, 0 warnings (broken links and anchors, alt text, wide tables, heading levels).
- Renders, final text: desktop and phone, light and dark, folds closed and open (`render-r3/`). No table scrolls sideways on the phone width (390 px). `renders/` has the desktop-light before and after, and the phone-light after (plus before). The three new files are plain `.log` text, so they have no rendered page.
- No lab host names, IPs or lane IDs were added to the page. The new logs carry only a container hostname and boot_id, and the same boot_id is already in the published 14 December harness logs.

## Council

All three rounds were prose rounds on `docs.patch` with critic openai/gpt-6.3-astra (cut pass and reader pass). Every round came back clean with 0 blocking points. Files are in `COUNCIL/DOCS-PROOF-VIRTGPU-20261221/round-{1,2,3}` on the lab host.

| Round | Cuts | Answer |
|---|---|---|
| 1 | 14 | 8 accepted, 1 in part, 5 rejected with reasons; 6 skim sentences: 4 kept (base facts), 1 deleted, 1 merged |
| 2 | 20 | 11 accepted, 5 in part, 4 rejected with reasons; 5 skim sentences kept with reasons |
| 3 | 19 | none applied: round 3 is the last allowed and came back clean, and an edit after it would be unreviewed text; 4 skim sentences kept (base facts) |

Round 3 reviewed the exact `docs.patch` delivered here (`cmp` against `round-3/inputs/docs.patch` matches).

## Models

| Step | Model |
|---|---|
| Plan, rewrite of README.md, council answers, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; the writer gate fell back from Fable 5.2, which wasn't available at lane start). One attempt after round 1 was declined by the provider, and the turn ran again on Claude Opus 5.5, so no other family wrote any text. |
| Text review (cut and reader passes, rounds 1 to 3) | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| 21 December upstream delta (source of facts) | Gemini 4 Neon, from that lane's record |
| 21 December verification and harness runs (source of facts and logs) | Claude Opus 5.5, from that lane's record |
| 14 December finding, runs and fix | as listed on the page, unchanged from the base page |

## Follow-ups (not in this patch)

- `docs/audits/exp-u35-2026-12-14.md` lines 50 and 106 repeat the two stale statements ("no system can run this code" and that the frontend can't drive the server).
- The rutabaga_gfx proof page could note that its three cross-domain bugs are still in the fork that qubes-virtgpu-host main pins (`ec9b7409aa7b`), by the source.
