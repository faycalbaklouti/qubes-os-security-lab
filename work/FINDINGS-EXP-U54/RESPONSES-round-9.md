# Answers to council round 9 (FINDINGS-EXP-U54, prose)

Round 9 had two valid critiques. GPT 6.3 Astra raised 1 blocking and 5 non-blocking points, and Gemini 4 Neon raised 0 blocking and 6 non-blocking points, with the verdict "ready after the non-blocking changes". Gemini 4 Carbon timed out after 900 s. Every point was checked against the scripts, the logs and the source. The blocking point is fixed in the three pages that made the claim, and Neon's six points are applied. The author of these answers and of the revision is Claude Opus 5.5, through the writer gate.

`git diff --shortstat` before: 70 files changed, 9313 insertions. After: 70 files changed, 9313 insertions. The edits replace sentences inside existing lines and table cells, so the line count did not change.

## Blocking point

| # | Point | Outcome |
|---|---|---|
| Astra B1 | Three pages say that the deleted service file under `/etc/qubes-rpc` is gone from the drop 2 listing, but the check cannot see that entry. | Fixed, and the claim was wrong, not only unproven. The drop 1 log lists the entry as `/etc/qubes-rpc/ai.Exec (deleted)` (`first-run-02-image-inspection.log` lines 211 and 381). The drop 2 script matches the file name field against `ai\.Exec$` (`drop2-02-image-check.sh` lines 15 and 115), and the `(deleted)` suffix stops the match. The unanchored `ai-exec` pattern is why the deleted directory still matched (`drop2-02-image-check.log` line 271). A `grep` by the author of the drop 2 file listing that the check read, which is still on the analysis host and is not published, finds `/etc/qubes-rpc/ai.Exec (deleted)`. So the entry is still there. No published log shows it, so the pages now don't claim either outcome. The drop 2 page says: "The log does not show whether the deleted entry of the service file in `/etc/qubes-rpc` remains. The pattern in the script ends at the file name, and the listing adds `(deleted)` after the name of a deleted entry." The image hygiene page says: "The drop 2 log does not show whether the deleted entry in `/etc/qubes-rpc` remains." The audit notes row 8 now reads "The three scripts now match the source, and the four build leftovers that section 8 names remain." Section 8 names two older kernels, an unused binary, a build host name and the deleted directory entry of a build-only service, and `drop2-02-image-check.log` lines 270 to 276 list all four. The earlier "Most build leftovers remain" rested on the wrong claim. The script and its log stay as they ran, because the proof folders publish runs as they happened. |

## Non-blocking points

| # | Point | Outcome |
|---|---|---|
| Astra N1 | Keep the advisory's order, the grounds table below the lead and the separate Verify section. | No change. |
| Astra N2 | Keep the audit overview, the proof pages and the separate drop 2 comparison. | No change. |
| Astra N3 | Accept the round 8 corrections to the reproduction steps, helper names, metadata comparison, install recovery and boot settings. | No change. |
| Astra N4 | Accept the round 8 corrections to the TCP exception, the sampling window, disposable defaults, the download qube and the profile search. | No change. |
| Astra N5 | Keep the other evidence qualifications, and keep the reviewer with an empty answer out of the disclosure. | No change. Gemini 4 Carbon returned no valid critique in rounds 5 to 9 and is named on no page. |
| Neon N1 | W12: "the script's check" on the checks page. | Fixed: "So when the script runs against the site after drop 2, its check of the metadata hash fails." |
| Neon N2 | S6: drop 2 row 5 has a 37-word sentence. | Fixed. Split into "The setup script treats an absent service key as on (its line 8 and lines 53 to 55). Before that, it checks that the qube provides no network and is an app qube or a disposable with a GUI." The link to lines 40 to 50 of the script stays on "checks". |
| Neon N3 | The install page's drop 2 paragraph leaves out the net qube exclusion. | Fixed: "in app qubes and disposables with a GUI that provide no network" (`qubes-user-calls-setup` at `7824c4da`, lines 41 to 46, in `SOURCE-EXCERPTS.md`). The three pages now agree. |
| Neon N4 | Drop 2 row 3 says "so the daemon starts" about an image that was never booted. | Fixed: "so the daemon would start at boot". |
| Neon N5 | The base patches page leaves out `maxmem` in the second run's settings. | Fixed: "It then set the memory and the maximum memory to 2048 MB, the start-up limit to 600 seconds and the `qrexec` feature to 1" (`second-run-full-update.sh` lines 29 to 32, `second-run-update-right-after-boot.sh` lines 31 to 34). |
| Neon N6 | The Files row says that single-finding scripts sit in their own folder, but `first-run-errata2txt.py` sits in the checks folder. | Fixed: "The scripts of a single finding are in its own folder, except `first-run-errata2txt.py`, which made the errata list in the base patches folder." `PLAN.md` decision 6 notes the same exception. |
| CHOICE (both) | Keep the layout, the install check first and the documentation first for the net qube role. Omit the unsupported comparison. | Done as above. |

## Checks after the revision

- `style-check --kind issue` on the seven pages that changed in rounds 8 and 9: exit 0, no FAIL. The WARNs are the same as before: S6 on each `Models used:` line, and W11 on lines 27 and 40 of the drop 2 page.
- `render_md.py --check`: no error. The new anchor `#8-source-against-image` resolves. The Files row on the checks page is now 421 characters long in the Markdown source. The render tool reports that as a readability warning only, and the row wraps normally when rendered.

## Round count

The submission council skill asks for an arbiter round when blocking points are still open after round four. Rounds 3 and 4 were replaced by round 5, and rounds 6 and 7 were incomplete. The one blocking point of round 9 is accepted and fixed, so no point is in dispute for an arbiter to decide. Round 10 checks the revision.
