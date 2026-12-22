# Council DOCS-XEN-WAVE-NOTES-SOL, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 6 cuts applied, 3 not found | - | - | 237 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 219 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-XEN-WAVE-NOTES-SOL/round-2/cut-docs.patch` (6 cuts applied, 3 not found in the text).

### Cuts

- DELETE "Step 3"
- DELETE "(Xen §5.1, Step 1)"
- DELETE "(Step 3)"
- DELETE "The independent check was source-only."
- DELETE "No broader impact was shown."
- DELETE ", 88 of 88 turns"

### Reader

1. This patch adds a new audit notes page (`docs/audits/xen-per-file-2026-12-notes.md`) documenting nine Xen reliability, correctness, and hardening issues from December 2026 that were not classified as security findings. It also adds a tracker correction explaining that earlier records wrongly treated XSA-511's inapplicability as settling `populate_physmap()`, even though the upstream XSA-511 fix for a missing deferred TLB flush is absent from the audited Qubes OS `r43` and `r44` Xen trees and live impact remains unverified.

2. In the tracker itself, earlier records called XSA-511 inapplicable and marked `populate_physmap()` clean despite the missing patch, leaving readers with an unsupported clean verdict for the audited `r43` and `r44` trees; what goes wrong in existing documentation for the nine non-security notes is not stated. Within the audited Xen 4.19.6 (`r43`) and 4.22.0 (`r44`) snapshots, the page describes nine non-security issues affecting Xen hosts, Qubes OS guests, or dom0 logs (host MSI IRQ exhaustion by a device-model caller causing `sys-net` to lose MSI-X on restart, lost legacy AMD/Hygon SSBD settings or a host crash on CPU bring-up, wrong upper register bits on emulated `PEXTRB`/`PEXTRW`, Credit2 idle CPUs stuck in C1 on multi-runqueue hosts, a small libxl config leak on failed soft reset, guest `0xE9` output bypassing Xen's normal log level, an early IOMMU error revealing domain ID existence before XSM, unprivileged firmware RMRR/IVMD queries, and shared console-log timestamp state across guests), plus an unverified missing deferred TLB flush in `populate_physmap()`. The intro states that these notes do not describe packages installed today.

3. The patch adds one standalone Markdown file, `docs/audits/xen-per-file-2026-12-notes.md`, containing a summary table and nine short subsections for the non-security Xen findings, a "Tracker corrections" section revising earlier XSA-511 and `populate_physmap()` conclusions, a collapsed table listing the AI models used per step, and an AI-assistance disclosure line. It does not modify any earlier tracker records, index pages, code, or patches.

4. Not stated. The patch does not explain why these nine findings and the XSA-511 correction are grouped into a single unlinked notes page instead of updating the referenced records directly, linking from `README.md`, or linking out to separate proof pages.

5. Before merging, I would check or ask about the following:
- Direct file permalinks in "Tracker corrections": the "earlier tracker records" link points only to the top-level `/work` directory at commit `c26955c67a70131c8511afb863c38064e5a377dc` (which holds over a thousand subdirectories), while the text cites line 19 of a summary and lines 37 and 87 of coverage notes without naming `work/EXP-U24-ver/SUMMARY.md` or `work/EXP-U68/covered-clean.md`. Those links should point directly to the cited files and lines, and I would check whether those earlier records should also cross-reference this correction.
- Ambiguous `AGENTS.md` citation and unexplained jargon: citing "`AGENTS.md` §5.1, Step 1" and "Xen's Step 1" is confusing in a repository that has its own top-level `AGENTS.md` (which has no §5.1 or Step 1); the text should make clear that it refers to `AGENTS.md` in upstream `xen.git` and briefly state what that rule says. In "Tracker corrections", saying live testing "remains gated" is unexplained internal workflow shorthand and should state what blocks verification.
- Unlinked "earlier pre-XSM check": the "Early device-group result" section refers to an earlier pre-XSM check without a link or identifier, and searching `docs/`, `advisories/`, and `proofs/` does not locate it. It needs a concrete link or explanation.
- Missing evidence links, snapshot provenance, and upstream status: three notes report experimental runs (three nested boots exhausting MSI IRQs, emulated Zen 1/Hygon runs causing a lost SSBD setting and host crash, and three debug-build forced-emulation runs with disassembly for `PEXTRB`/`PEXTRW`) without linking to proof directories, commands, or raw logs. Unlike other audit summaries in `docs/audits/` (such as `dom0-core-and-xen-notes-2026-12-13.md`), the page omits the exact git commits and Qubes package or patch-queue versions for the `r43` and `r44` snapshots (aside from one `r44` build string under MSI), omits a link to upstream commit `3b5ad9efd286` and which branches carry it, and does not note whether any of the other eight issues were reported upstream.
- Technical clarifications to verify: under "Legacy SSBD on CPU bring-up", check whether dom0 S3 suspend/resume brings secondary CPUs back online on Qubes OS rather than stating that Qubes OS does not bring CPUs online in normal use; under "Tracker corrections", briefly explain why `populate_physmap()` can skip its deferred TLB flush even without `xsm=silo` or `scrub-domheap` so the correction is self-contained; under "libxl soft reset", clarify that the bug is a memory leak of a copied config rather than losing a saved configuration and name the relevant function in `libxl_create.c`; under "Credit2 idle states" and "Reserved device memory", consider naming the specific functions or hypercall operation (`XENMEM_reserved_device_memory_map`) and noting whether Credit2 multi-runqueue scheduling applies on Qubes OS defaults.
- Discoverability: the patch does not link `docs/audits/xen-per-file-2026-12-notes.md` from `README.md` or any audit index; confirm whether it is intentionally standalone or needs an index link.
- Opaque labels in the collapsed models table: the table uses unexplained internal wave codes (`B1` through `B4`) that do not map to the page's section headings, so readers cannot tell which models handled which finding.
- Minor Markdown and copyediting defects: a double space in the `PEXTRB`/`PEXTRW` section suggesting a deleted word between "Xen's" and "or", a line break before the period after "device model" and a space before the period after "exhaustion shown" in the `libxl` section, missing backticks around `r43` and `r44` plus a trailing space in "Early device-group result", and an extra blank line in "Reserved device memory".

6.
- "They did not measure behavior on affected hardware or how often this happens there."
- "The other two rest on source inspection."
- "The audit did not run a host test."
- "The audit did not measure the bytes lost or run a live test."
- "The code is present in both Qubes OS snapshots."
- "Both Qubes OS snapshots have this code."
- "The first conclusion does not establish the second."
- "Written with AI assistance: AI models checked the records and rendered page and wrote and reviewed these notes without human review."

7. There is no "Testing and verification" collapsed section in this text; the only collapsed section is titled "Models used for the findings and this page". If a "Testing and verification" section existed, I would open it because three notes claim boot, emulation, or debug-build test results with no commands, logs, or proof links in the visible text. As for "Models used for the findings and this page", I would skip opening it on a routine first pass unless auditing model provenance (and in the raw diff, its rows use unexplained `B1` through `B4` labels anyway).
