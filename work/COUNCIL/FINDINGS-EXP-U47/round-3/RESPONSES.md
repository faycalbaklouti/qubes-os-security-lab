# FINDINGS-EXP-U47, round 3 responses (prose)

Revision author: anthropic/claude-opus-5-5 (ai-gateway-anthropic route), 15 Dec 2026 13:50-14:05 UTC. No Gemini model wrote any page text.

State of this round: `RESULT: incomplete`. One valid critique: ai-gateway/gemini/gemini-4-neon (blocks submission, 2 blocking points). openai/gpt-6.3-astra returned only its routing line (160 bytes, no review), and ai-gateway/gemini/gemini-4-carbon hit the 900 s critic limit with no answer. Both count as not done. Round 4 judges the revision below.

Size against the round-3 input (`git diff --no-index --shortstat`, visible words):

| Page | Change | Words |
|---|---|---|
| audit notes | 8 insertions, 6 deletions | 2482 -> 2512 |
| IDE proof | 6 insertions, 4 deletions | 1851 -> 1879 |
| LSI proof | 4 insertions, 4 deletions | 1982 -> 2006 |
| fuzzing campaign | 5 insertions, 3 deletions | 1384 -> 1455 |

Reason for the growth: the build-provenance point asked for which builds carry the harness and which don't, and the `CONFIG_STUBDOM` point asked for the check behind the claim. Every other change is a rewording of the same length.

## Gemini 4 Neon, blocking

1. "Not covered" states that the Xen platform MMIO BAR writes didn't run. Accepted. `harness/targets.sh` puts `xen-mmio` in the `xenplat` object set, and four of the five `xenplat` runs (waves 2 and 3) have no kept logs, so non-execution isn't shown. The bullet now reads: "At run time, the `xen_pt` hot-unplug teardown. The MMIO BAR writes of the Xen platform device don't appear in the kept logs either." The `xen_pt` part stays: the `xenpt-*` targets list only `xen-pci-passthrough`, so no run in any wave could unplug the device.
2. The `r43` row and which builds carry the harness. Accepted. Checked: `harness/build.sh` makes exactly `r43`, `r43f2`, `main2`, `main2q`, `master` and `masterfix` (its two `case` branches), adds a stand-in for the Qubes GUI display backend to the four builds of the 9.0.2 and 11.1.3 trees, and runs `audit_harness.py` on all six (its last step). `main2trim` and `r43f2trim` are copies of `main2q` and `r43f2` (`reproducer/build2.sh`), `mastertrim` a copy of `masterplain` (`reproducer/build.sh`). The verifier's ten matrix builds came from its own script: `cp -a` of the same sources, `configure` with sanitizers, `ninja qemu-system-i386`, a "Qubes GUI display backend stubbed" stand-in for the two stubdomain trees, and no harness step (its transcript on the old lane host). Changes: the Builds intro says the first six rows come from `harness/build.sh` and carry the harness, the four 9.0.2 and 11.1.3 builds also carry the GUI stand-in, and a build that adds a prototype fix keeps everything its parent carries; the `r43` row says "no tracker or prototype fixes: the shipped source" instead of "queue only"; a sentence under the table says the matrix was built separately from the same sources without the harness, with the same kind of GUI stand-in on its 9.0.2 and 11.1.3 builds. The "As shipped" definition on the audit, IDE and LSI pages now points to the build tags for the test-only changes some builds carry. The comments at the top of `harness/build.sh` ("unmodified", "queue only") stay as written, because the script is a verbatim copy; the table under it is what describes the builds.

## Gemini 4 Neon, non-blocking

1. `live/` row out of step with the three starts. Accepted: "`live-lab-default-hvm-boot.log` has the early boot of the first start and the check for QEMU processes in dom0; `live-lab-dm-argv.log` has the device-model command lines of the other two starts".
2. Singular "It" after two plural sentences. Accepted: "The fuzz binary also took a second route to the bug, ...". Checked in `first-runs/fuzz-binary-routes.txt`: both routes end in the heap use-after-free on the `main2` and `master` fuzz builds.
3. "It rates it MEDIUM" and "also on such an HVM". Accepted on both pages: "The advisory rates the bug MEDIUM ...", the next sentence starts "It counts ..." (its antecedent is the advisory, the subject of the previous main clause), and the qualifier is "even on such an HVM".
4. Remaining "new" wording. Accepted: "the prototype fix for the TRIM abort" (audit page) and "the assertion of the [IDE TRIM abort]" (campaign page). The IDE page's "registers as a new request" is QEMU terminology and stays.
5. Scope and cross-reference slips. (a) Accepted: "Wave 1 ran one `ide-hd` job on each of the 9.0.2 and 11.1.3 fuzz builds, and only the 9.0.2 job found a problem." (`campaign-stats.md`: `main2/ide-hd` crash 0, `r43f2/ide-hd` crash 5). (b) Accepted: no file in the IDE folder had a machine ID replaced, so its scrub footer no longer says so; the LSI footer keeps it (`live/` has `<machine-id>`). (c) Accepted: "The [build script][buildsh] counts it in the generated QEMU configuration header, and every completed [build log][buildlogs] prints 0." (`harness/build.sh` line 137 runs `grep -c "CONFIG_STUBDOM" config-host.h`; the five completed logs print `0` right before their `== built` line; the failed `build-r43f2.out` has no such line, hence "completed"). (d) Accepted: `11326c` is linked in the lead. (e) Accepted: the diagnostic results are two sentences ("... and [one 64 KiB entry](...). It also kept the QEMU IDE tests at 27 passed and 1 skipped (...). That build was a check of the idea, not a patch.").
6. Claims table and other round-2 answers hold. Agreed; nothing to change.

CHOICE (keep `campaign-stats.md` byte for byte with the correction beside each link, keep the eight-row claims table, keep both prototypes unpublished): agreed; this is what the pages do.

## Changes no point asked for

None.

## Checks after this revision

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on all four pages; the one WARN per page is S6 on the `Models used:` line (one required disclosure sentence).
- `render_md.py --check`: 0 errors, 0 warnings on all four pages.
- The `Models used:` lines are unchanged: round 3's only valid critic, Gemini 4 Neon, is already named.
