# Responses to council round 3

The reader restated the scope, nine findings, test limits and correction.
The round reported no open reader points. The reviewed input patch and
the delivery patch match byte for byte.

1. Keep both suggested cuts as brief scope statements. The SSBD sentence
   says plainly what a guest cannot do, rather than making the reader
   infer that from the tested dom0 operation. The extraction sentence
   explicitly says why the observed result is an instruction
   correctness issue. The user requested these per-note boundaries.
2. The Xen file is upstream, not an internal audit guide.
   `xen-project/xen@28bd01fa26a3:AGENTS.md` §5.1 lists guest reach in
   Step 1 and cross-boundary effects in Step 3. The soft-reset note
   gives the respective yes/no reasons. No text change is needed.
3. The handoff summary names the older records and line numbers exactly.
   Public-file permalinks contain audit IDs rejected by the checker.
   The page instead gives the base-pinned folder, record topics and
   lines. Updating those records and adding an index link are outside
   this single-file patch. The correction does not disclose why a
   security-impact test was held or provide a way to reproduce it.
4. The page is an evidence summary. The user requested findings without
   triggers. This patch does not link raw lab files or reproduction
   procedures. The source map and available verification records are
   named in the lane summary. Packaging revision hashes are from
   `qubes-vmm-xen`; the cited libxl behavior is a lost in-memory copy,
   not an on-disk configuration disappearing.
5. Keep the tested-path qualifiers. The device-model test showed loss
   of service, not a guest-only result. The SSBD note describes that
   tested CPU-online path, not every event that brings CPUs online.
   The extraction statement applies only to the measured compiler
   builds, not all builds. The source-only notes name the actual
   metadata seen and make no broader isolation claim. Alternative
   paths and builds were not investigated in this documentation lane.
   The public MSI fix link resolved. The published XSA and the Qubes
   OS tracker page resolved. The earlier-record references were
   checked through the same Git objects as the pinned tracker base.
6. Keep the sentences listed in answer 6 for source-versus-runtime
   and release scope, KSM state, tested effects, or attribution.
   The SSBD double space appeared in the tool's cut copy. It is not
   present in the patch rendered and handed off.
