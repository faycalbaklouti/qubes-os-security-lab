# Council DOCS-XEN-WAVE-NOTES-SOL, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 1 cuts applied, 1 not found | - | - | 212 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 157 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-XEN-WAVE-NOTES-SOL/round-3/cut-docs.patch` (1 cuts applied, 1 not found in the text).

### Cuts

- DELETE "A guest cannot do that on its own."

### Reader

1. This patch adds a new audit notes page (`docs/audits/xen-per-file-2026-12-notes.md`) summarizing nine Xen reliability, correctness, and hardening issues found during a December 2026 audit of Qubes OS 4.3 (`r43`, Xen 4.19.6) and 4.4 (`r44`, Xen 4.22.0) snapshots that were classified as non-security findings. For each issue, it states the observed or inferred behavior, the evidence level (ranging from nested boots and emulated CPU tests down to source inspection), the rationale for keeping it outside security scope, and the relevant Xen source files. It also adds a short correction stating that earlier tracker records wrongly marked `populate_physmap()` clean for XSA-511 while live impact on Qubes OS remains unverified.

2. In this repository today, readers consulting earlier tracker records under `work/` (at commit `c26955c67a70131c8511afb863c38064e5a377dc`) get inaccurate XSA-511 status: one summary called XSA-511 inapplicable, and coverage notes marked `populate_physmap()` clean even though the audited `r43` and `r44` trees lacked the XSA-511 deferred TLB flush fix. For the nine non-security notes themselves, what goes wrong in the repository today without this file is not stated.

   In the audited Xen snapshots themselves, the page describes nine issues affecting specific hosts or callers: failed MSI mappings leaking all 1,570 free host MSI IRQs under device-model privileges so `sys-net` loses MSI-X after a restart (tested on a Qubes 4.4 dev build); a CPU-online operation on legacy AMD Zen 1 / Hygon CPUs clearing a sibling thread's SSBD setting or crashing the host (emulated tests); `PEXTRB`/`PEXTRW` emulation leaving stale upper bits from the guest's own register (Xen 4.22.0 debug build with forced emulation); Credit2 hosts with multiple runqueues capping idle CPUs at C1 after a polling vCPU moves; a small libxl domain-config leak on failed HVM soft reset (capped by libvirt destroying the guest); guest `0xE9` debug-port output bypassing the normal Xen release log threshold; an IOMMU device-group error returned before XSM checks; `XENMEM_reserved_device_memory_map` returning static host firmware ranges without a privilege check; and shared console-timestamp state letting one guest's console activity affect whether another guest's next log line gets a timestamp.

3. It creates one new Markdown file, `docs/audits/xen-per-file-2026-12-notes.md`, recording the audited `r43`/`r44` Xen versions and packaging hashes, an overview table and nine short sections for the non-security findings, a "Tracker corrections" section for XSA-511, four reference links, a collapsed section listing the models used, and an AI-assistance disclosure line. It does not modify any existing tracker records, index pages, or `README.md`.

4. Not stated. The text explains why each finding was excluded from security classification, but it does not explain why these notes are grouped into a new standalone file under `docs/audits/` or why the XSA-511 mistake is noted here instead of correcting the earlier `work/` files in place.

5. Before merging, I would check or ask:
   - What "§5.1 of upstream Xen's `AGENTS.md`", "Step 1", and "Step 3" in the `libxl soft reset` section refer to. Upstream Xen does not ordinarily govern triage through an `AGENTS.md`; this looks like either a misattribution of an internal audit guide or an unlinked reference that readers cannot verify.
   - Which specific files under `work/` at commit `c26955c67a70131c8511afb863c38064e5a377dc` contain "line 19 of its summary" and "lines 37 and 87 of its coverage notes", whether those line numbers and claims match the files, why those earlier records are not also updated or cross-linked directly, and what "remains gated" means for XSA-511 live testing.
   - Where the raw logs, commands, and reproducers live for the three findings that cite test runs (the three nested MSI boots, the emulated Zen 1/Hygon host-crash runs, and the three debug-build `PEXTRB`/`PEXTRW` runs plus GCC 14.2.0 disassembly), since none of them link to proof artifacts in the repository.
   - Which packaging repository owns commits `60777e871b5a` and `9b0525df4bcc` (presumably `qubes-vmm-xen`, but unnamed and unlinked), and which exact functions/paths are meant where only bare files, line numbers, or libvirt versions (`10.5.0` and `12.8.0`) are given, plus whether the `libxl soft reset` leak is in `libvirtd` memory or on disk.
   - Four threat-model and technical details before endorsing the non-security classifications:
     - **MSI interrupt allocation:** On Qubes OS, HVM device models run in untrusted stubdomains rather than dom0. I would check whether a compromised stubdomain or HVM guest can reach `xen/arch/x86/physdev.c:126` and exhaust host MSI IRQs affecting `sys-net`, rather than relying only on Xen treating device-model privileges as an ordinary bug. I would also verify upstream commit `3b5ad9efd286` and the `r43` line location.
     - **Legacy SSBD on CPU bring-up:** Whether S3 suspend/resume on Qubes OS brings secondary CPUs online through `amd_init_ssbd()` (which would challenge calling CPU-online "outside normal Qubes OS use"), how "modeled the shared register" worked alongside "unmodified Xen 4.22.0", and what caused the host crash.
     - **Byte and word extraction:** The note states the stale bits came from the guest's own register, yet says disassembly confirmed this only in GCC 14.2.0 `-O2` test builds and "not in every compiler build." I would check `pextr` in `x86_emulate.c` to be sure this is simply missing zero-extension of the guest destination register rather than uninitialized-variable UB that could leak hypervisor stack/register contents under other compilers (including stock Qubes Fedora builds).
     - **Early device-group result and Reserved device memory:** Whether an unprivileged guest can even reach `xen/drivers/passthrough/iommu.c` line 633/634 past outer domctl checks, and whether exposing host firmware RMRR/IVMD physical ranges via `XENMEM_reserved_device_memory_map` is confirmed acceptable under the Qubes threat model.
   - Whether `docs/audits/xen-per-file-2026-12-notes.md` is supposed to be linked from `README.md` or an audit index so it is not orphaned, whether all four URLs resolve to the expected targets, and the minor formatting quirk (double space and short line break in the Legacy SSBD section).

6. - "These results describe those snapshots, not packages installed today."
   - "KSM was off."
   - "They did not measure behavior on affected hardware or how often this happens there."
   - "The audit did not run a host test."
   - "Under §5.1 of upstream Xen's `AGENTS.md`, that meets the guest-reach test in Step 1."
   - "It does not show the shared resource exhaustion considered in Step 3."
   - "The audit did not measure the bytes lost or run a live test."
   - "The result does not include anything from that domain's memory."
   - "It does not return hypervisor memory or another domain's data."
   - "Written with AI assistance: AI models checked the records and rendered page and wrote and reviewed these notes without human review."

7. There is no "Testing and verification" collapsed section in this text; the only collapsed section is "Models used for the findings and this page", which I would leave closed during a normal review unless I needed to audit model provenance. If a "Testing and verification" section were present, I would open it: the page makes concrete experimental claims (three nested boots exhausting 1,570 MSI IRQs and breaking `sys-net`, emulated Zen 1/Hygon host crashes on unmodified Xen 4.22.0, and forced-emulation `PEXTRB`/`PEXTRW` runs plus GCC 14.2.0 disassembly) with no linked logs or reproducers in the visible prose, and I would also want to see how the cited `work/` line numbers, snapshot hashes, links, and rendered page were checked.
