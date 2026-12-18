# FINDINGS-HW-AMD1BM-20261217: AMD Zen 5 bare-metal results for the tracker

All results of the 17 December bare-metal checks on the AMD Ryzen 7 9700X are in `docs.patch`: six proof folders, one audit notes page and one dated paragraph in advisory 77. No new security issue, so no new advisory. Nothing was queued, posted or pushed. The patch applies on tracker HEAD `ad086bfd19df84e7bfc2449f6f7f26a26f632b25` (BASE.txt) with plain `git apply` (it is a `--binary` diff, see "host-changes.txt" below). docs.patch: 8,044,780 bytes, sha256 `dbd0b1f8257936ad44b0160fc01937240d4b378a059764b2e6255bf12e21a19f`, 1,226 paths (1,225 added, 1 modified; FILES.txt).

Apply notes for the publisher, from a dry run on a clean worktree at BASE (`git apply --check` OK, `git apply` OK, all eight paths byte-identical to my tree afterwards, `git add` of an `.a` log stores plain text, not an LFS pointer):

- `git apply` warns about 286 added lines with trailing whitespace. They are verbatim log lines (for example `xen_changeset          : `); don't use `--whitespace=fix` or `error`.
- git-lfs prints "Encountered 175 files that should have been pointers, but weren't" during `git apply`, because the folder's new `.gitattributes` is written in the same step. It is harmless: the files are written unchanged and `git add` keeps them out of LFS.

skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council 2026-12-18T00:30Z (no compaction during the lane). The tracker has no guide under `qubes-code-quality/references/repos/`.

## Each finding

| Finding | Verdict (the verifier's where it differed) | Tag on the page | Where it went | Page in docs.patch | Source files |
|---|---|---|---|---|---|
| Lazy FPU AVX-activity signal on real Zen 5 | confirmed; `eager-fpu=1` removes it | `sec:low` (advisory 77; #11369 itself is `feat:low` with the maintainers' `security` label) | advisory 77 paragraph, audit page; supports QubesOS/qubes-issues#11369 | `proofs/QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu/` | R/HW-AMD1BM-20261217/proof-for-publish/ same name; R/HW-AMD1BM-20261217-ver/SUMMARY.md check 1 |
| Cost of `eager-fpu=1` | confirmed, with the verifier's two caveats (t-quantile approximation, wake512 run 5) | none, a measurement | advisory 77 paragraph, audit page | `proofs/QubesOS__qubes-issues__11369-amd-zen5-eager-fpu-cost/` | same, check 2 |
| Upstream XTF on real SVM, NPT, AMD-Vi | confirmed clean (0 failures in 132 runs) | none | audit page | `proofs/QubesOS__qubes-vmm-xen__4.19.6-9-amd-zen5-svm-npt/` | same, check 3a |
| XSA-538 on real NPT | confirmed: 4.19.6-9 rejects 5/5, 4.19.6-7 aliases 5/5; fixed in R4.3 since 4.19.6-8 (advisory 81) | `sec:high` (advisory 81) | audit page, with EXP-U68's folder | same svm-npt folder plus `proofs/QubesOS__qubes-vmm-xen__xsa-538-gfn-bounds-live/` | same, check 3b; R/EXP-U68/proof-for-publish/, R/EXP-U68-ver/SUMMARY.md |
| MSI-X stale entry after `xl pci-detach -f` | confirmed on bare metal | `sec:low` for Xen (advisory 86) | duplicate of our 17 December mail to the Xen Project security team (recipients not named on the page); audit page | `proofs/xenproject__xen__msix-bare-metal-amd-vi/` | same, check 3c-1 |
| MSI-X descriptor race | confirmed on bare metal without a crash trace (2 of 2 restarts, 0 in the 303 s control) | `sec:mid` for Xen, `bug:mid` for Qubes OS (advisory 85) | duplicate of our 17 December mail to the Xen Project security team; audit page | same msix folder | same, check 3c-2 |
| xHCI passthrough host resets | confirmed, non-security reliability bug | `bug:mid` (the verifier's proposal) | tracker note only, section "Host resets when a USB qube takes a controller from dom0" of the audit page; related to open, user-reported QubesOS/qubes-issues#8322 (checked anonymously: open, filed by a user, `P: major`) | `proofs/QubesOS__qubes-issues__amd-zen5-xhci-usb-qube/` | same, check 4 |
| Row 11, USB device behind qvm-usb | not run, no BMC virtual USB device | none | audit page, "What still needs hardware we don't have" | same xhci folder | same, check 4 |

Hardware still missing, as listed on the page in words, mapped to the internal plan rows (COVERAGE-GAPS-20261217/PLAN.md section 3.1): row 11 (USB device behind a passed-through controller), #8322 board and serial capture (row 11 remainder), rows 1 and 3 (DMA-capable device for the IOMMU half of XSA-538), row 5 (other AMD generations; Intel hybrid CPU for E-core L2 clusters and CPUID leaf 0x1F; HWP Intel-only), row 12, row 13, rows 37, 39, 40, 97, rows 44, 82, row 56, row 58, row 95. The page doesn't cite row numbers, because the plan isn't a public page.

## What changed in the proof folders, and why

The logs and scripts are byte-identical to the lane copies (`diff -rq` against R/HW-AMD1BM-20261217/proof-for-publish and R/EXP-U68/proof-for-publish), except as listed. Each README was rebuilt from the finder's file with only these changes applied, so every other line is byte for byte as the brief asks (removed/added lines against the finder's file: lazy FPU 3/7, cost 1/7, USB qube 3/8, SVM/NPT 3/3, MSI-X 1/1, EXP-U68 1/3). Council cuts to finder-written lines that weren't wrong were rejected for that reason.

- `host-changes.txt` (all five HW folders): the copy ended at 23:36:37Z. I appended the lane's only later line of the host's `/root/e2e/SWAP.log` (23:41:00Z end: cleanup and final stock boot `84cbc385`), read-only from the host and scrubbed with the finder's own `scrub_copy.py` rules. The file keeps its 166 NUL bytes from the first host reset (they are in the host's log too), so git treats it as binary: `docs.patch` is a `git diff --binary`, and GitHub will show the file as binary with a working raw view.
- `proofs/QubesOS__qubes-issues__11369-amd-zen5-eager-fpu-cost/.gitattributes` (new): the tracker's `*.a filter=lfs` rule would have stored the 175 one-line `.a` run logs in LFS and put pointers into the diff. The file turns the LFS filter off for `.a` in that folder only, so they stay in normal git as text logs should.
- lazy-fpu `results.md`: marks the excluded run `L0-hvm-xin-covert-50` (verifier nit 1).
- lazy-fpu `README.md`: the `decode.py` command now passes run names without `.meta` (verifier nit 2; checked: the old command fails with `.meta.meta`, the new one reproduces results.md); "17 or 20 of 64, near chance" is now "only 17 or 20 of 64 bits, no better than guessing" (the decoder marks 12 and 7 slots unreadable in those runs and gives a chance probability of 0.9999; the council's reader questioned "near chance"); new "Independent check" section; models line.
- eager-fpu-cost `README.md`: "Independent check" section with the verifier's two caveats, which I recomputed myself (exact Student t: 0 of 37 metrics flip, up to 9% wider at df 1.09; wake512 run 5 under ondemand 7,285 to 7,909 wakeups on all five boots); models line.
- xhci `README.md`: the non-security reason is now denial of service (verifier), "Not tested" gains the second start in the hidden boot (verifier), the scrub sentence now says what the logs hold (48 audit lines of the lab's SSH sessions remain, 38 in the stage log and 10 in the second-reset evidence, with `<ip>` and `<fingerprint>`; the finder's script dropped audit lines only from ring files, none of which were published); "Independent check" section; models line.
- svm-npt `README.md`: the XSA-538 table showed full boot IDs and was 2 px wider than GitHub's desktop view (render_md ERROR); it now shows the 8-character prefixes. Models line.
- msix `README.md`: models line only.
- EXP-U68 `README.md`: one sentence linking the bare-metal arms under "What these runs don't show" (the only change that isn't a fix: it points a reader of the emulator record to the real-hardware result, as the brief asks to use the two together; easy to drop), and a per-step models line; `SHA256SUMS` README line updated (14/14 OK).

Checked against the raw logs (my own runs on aws2): the lazy totals (2,739,147,436 / 15,431,609,147 in 34 runs; 0 / 11,152,328,511 in 24), XCR0 0x2e7 in all 54 receiver logs and 0xe7 in raw PV, every fenced trace line of the msix, xhci and svm-npt READMEs, the XTF counts (76/27/1/0/28), the MSI-X queue counts 41 to 45, the 8.4 s USB qube start, the three USB controllers (AMD 1022:15b6, 15b7, 15b8), the L0 uptime (73 min), the XTF commit date (2 October 2025, aws xtf clone) and key `7f3fada4` (Qubes OS Release 4.3 Signing Key, fingerprint ...1C3D9B627F3FADA4).

Scrub scan on all 1,223 files: no lab host names, lane names, IPv4 or MAC addresses, instance IDs, lab paths or mail addresses. The finder's `scrub_copy.py` (it lists the real lab IPs) is not in any folder. `git check-ignore`: nothing ignored.

## Deliberate wording choices

- "No measured slowdown" is written as "no load slower beyond the spread between boots": pooled over all runs, the single-thread dom0 `EVTCHNOP_status` loop was 4.1 ns (+0.33%) slower with eager switching (0.49 to 7.74 ns, cost-table.md), while the three stock boots differed by 13 ns on it. The audit page says so in one sentence.
- An interval that includes zero doesn't rule out a small slowdown, as the council's reader noted. Recomputed from cost.json for the 19 rows of the cost table, the worst case the intervals between boots allow is 4.9% (the 99th percentile of the ping-pong on one CPU), then 4.6% (wakeups next to the AVX-512 loop) and 2.7% (a qrexec call from dom0). The audit page gives 4.9% and 2.7%. An earlier draft said "up to 2.7%" as if it were the widest; that was wrong and is gone.
- The MSI-X race on bare metal is "the host restarted in both runs", not "reproduced": the crash message wasn't captured there, and the fault site rests on the earlier nested runs (the verifier's qualification). The lead and the table say so.
- The brief's "22 items confirmed" isn't in the verifier's summary, which has seven verdict rows; the page says the check "confirmed all of them".
- Advisory 77: only the one paragraph was added, as the brief asks. It opens "That changed on 17 December 2026:" so that it reads in order after the Security grounds sentence "Nothing was measured on AMD hardware.", which the council flagged twice as contradicted. Its models line wasn't extended; the audit page names the model of the new paragraph. A judge may want the models line extended too.

## Follow-ups for the documentation lanes (not done here, by the brief)

- Advisory 77 has stale lines that the brief kept me from touching: "Nothing was measured on AMD hardware." (Security grounds), "the default case on AMD wasn't measured" (Classification row), "The cost on a CPU that switches lazily by default wasn't measured." (Workaround), and the first two items of "What was not tested". The new paragraph and the two proof folders answer all of them.
- docs/audits/xen-cpu-mitigations-review-2026-12-16.md still says the cost of eager switching on AMD is unmeasured (lead, finding 1, options table).

- Advisory 81 still says "Nothing ran on AMD hardware"; advisories 85 and 86 still say "Bare metal wasn't tested" and "Xen bug report written without a patch, not yet sent" (UPSTREAM-STATUS already says both went to the Xen security team on 17 December). The bare-metal folders above answer the first two.
- Index pages (README.md, advisories/README.md, docs indexes) need the links to the new audit page and folders.
- The finder's lane SUMMARY says 1,062 assistant messages; the verifier counted 246 assistant turns. Both say all on Claude Opus 5.5; no public page carries either count.

## Checks

- render_md.py `--check` on every new or changed Markdown page: 0 errors. Remaining warnings are the finder's code fences without a language (svm-npt, msix, EXP-U68) and long link targets in table cells that render as short link text; left as they are. Screenshots of the audit page (desktop and phone, light and dark) and of advisory 77 looked right; the findings table scrolls sideways on phones, as the other audit pages' tables do.
- style-check `--kind issue --repo faycalbaklouti/qubes-os-security-lab` on the audit page, advisory 77 and the six READMEs: 0 failures. WARN answer: every page has only `models-line` ("the per-step model list belongs on the proof page"); these pages are the proof pages and our own tracker pages, so the per-step list stays.
- Council (prose, `--repo faycalbaklouti/qubes-os-security-lab`, author `anthropic/claude-opus-5-5`, on docs-prose.patch, the Markdown part of docs.patch; the logs aren't prose): three rounds, each `RESULT: clean (0 open reader points)`, critic and reader GPT 6.3 Astra each time. Round 1: 34 cuts, round 2: 18, round 3: 15; every cut and reader point is answered in `round-N/RESPONSES.md` (on aws2 /srv/lanes/council/FINDINGS-HW-AMD1BM-20261217/, copied to R/COUNCIL/FINDINGS-HW-AMD1BM-20261217/). Between rounds I fixed what the reader raised: the XTF counts, the MSI-X race wording, the slowdown bound, the order of the advisory 77 paragraph, and the brief's byte-for-byte rule for the finder's lines (round-1 cuts to those lines reverted). After round 3 nothing new was written: only its accepted cuts and one deletion of a sentence the reader skipped. Size of the Markdown part (`git apply --numstat`, added lines in 8 files): 733 at round 1, 730 at rounds 2 and 3, 729 final, so it shrank with every round.
- Dry run of the final docs.patch on a clean worktree at BASE: applies, and the result is byte-identical to my tree (see the apply notes at the top).

## Models used, per step

| Step | Model |
|---|---|
| Bare-metal runs, harnesses, statistics, five proof READMEs (finder lane) | Claude Opus 5.5 (per the verifier, 246 of 246 assistant turns) |
| XSA-538 emulator record (EXP-U68) | Claude Opus 5.5 (576 of 576 assistant messages) |
| Independent checks (HW-AMD1BM-20261217-ver, EXP-U68-ver) | Gemini 4 Neon (ai-gateway, xhigh) |
| This lane: checks against the raw logs, README fixes, audit page, advisory 77 paragraph, PLAN.md, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; PI_MODEL of this session; Fable unavailable at start per family.note), no refusal fallback seen |
| Council rounds 1 to 3, cut pass and reader | GPT 6.3 Astra (`openai/gpt-6.3-astra`), checked by council.py against the model that answered |

## Files in the lane dir

`docs.patch`, `docs-prose.patch` (the Markdown part the council read), `BASE.txt`, `FILES.txt`, `PLAN.md`, `SUMMARY.md`, `STATUS` (written last).
