# Council DOCS-PROOF-XEN-N8-N9-SOL, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 1 not found | - | - | 262 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 389 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-XEN-N8-N9-SOL/round-3/cut-docs.patch` (0 cuts applied, 1 not found in the text).

### Cuts

- none

### Reader

1. This patch adds two standalone proof folders under `proofs/`—`xenproject__xen__hypfs-shared-path-buffer` and `xenproject__xen__vchan-socket-proxy-read-size`—each pairing a short `README.md` with copies of existing end-to-end test logs from `proofs/xen__staging-rfc-e2e-2026-12-12/`. The first page documents a race in Xen's `do_hypfs_op()` where concurrent control-domain HypFS reads overwrite a shared static path buffer, and the second documents an `EAGAIN` handling bug in Xen's `vchan-socket-proxy` that corrupts the buffered byte count and aborts the proxy. Both pages summarize stock-versus-patched nested-KVM runs on Xen `4.23-unstable` (`fd1959f8f6f5`) and explain why both bugs are control-domain functional issues rather than cross-boundary security vulnerabilities.

2. For this repository itself, what goes wrong today with the existing combined proof page (`proofs/xen__staging-rfc-e2e-2026-12-12/README.md`) is not stated. For the two Xen bugs being documented:
- In Xen's HypFS (`xen/common/hypfs.c`), tools running in Xen's control domain (which hold `XSM_PRIV`) can get the wrong value or an error when reading different HypFS paths concurrently, because `do_hypfs_op()` stores the path in one static buffer under a shared read lock. The text traces this to `5b5ccafb0c42` (present in Xen 4.14.0), with branches 4.17–4.22 checked in source only.
- In Xen's `vchan-socket-proxy` (`tools/vchan/vchan-socket-proxy.c`), the proxy running in the control domain can abort (`SIGABRT`) and stop forwarding when a local socket `read()` returns `-1` (`EAGAIN`), because it adds `-1` to the buffered byte count. The text traces this to `14fe3ace50c3` (present in Xen 4.14.0), with branches 4.17–4.22 checked in source only; no guest-triggered cross-boundary effect was shown.

3. In this repository, the patch adds two new proof directories—`proofs/xenproject__xen__hypfs-shared-path-buffer/` (a `README.md` plus `stock-debugn-e2e.log`, `patched-debugn-e2e.log`, and `patched-debugy-e2e.log`) and `proofs/xenproject__xen__vchan-socket-proxy-read-size/` (a `README.md` plus `e2e-vchan.log`)—without updating any other file in the repository to link to them. For the two underlying Xen patches described in the pages, the HypFS fix gives each call its own path buffer (exact mechanism not stated), and the `vchan-socket-proxy` fix skips updating the input buffer count and skips the verbose print on `EAGAIN`; neither patch itself is included or linked.

4. Not stated. The patch does not explain why these two entries are being split into standalone folders with duplicated logs instead of keeping or linking into `proofs/xen__staging-rfc-e2e-2026-12-12/`, nor does it explain why a per-call buffer was chosen over other locking or allocation options for HypFS.

5. Before merging, I would check or ask:
- **Factual error on `insiz` signedness in `vchan-socket-proxy-read-size/README.md`:** The text calls the buffered byte counter an unsigned count, whereas the repository's own analysis (`work/XF44-0247/CHECKLIST.md`, `advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md`, `audit/phase2/stubdom-virt.md`, and the tested patch in `work/XK-e2e/kits/xen-vchan-socket-proxy-eagain/`) all show `insiz` is a signed `int` (`int insiz = 0;`) that goes negative (`-1`) and only wraps when converted to `size_t` in `libxenvchan_write()` and `memmove()`. That wording needs to be checked against `tools/vchan/vchan-socket-proxy.c` at `fd1959f8f6f5` and corrected if `insiz` is signed.
- **Exact log duplication and unlinked orphan folders:** All four `.log` files are byte-for-byte duplicates of files already committed under `proofs/xen__staging-rfc-e2e-2026-12-12/xen-hypfs-path-buffer-1/` and `xen-vchan-socket-proxy-eagain-1/`, and nothing in the repository (`README.md`, `advisories/UPSTREAM-STATUS.md`, `proofs/xen__staging-rfc-e2e-2026-12-12/README.md`, or advisories `31-MEDIUM` / `45-MEDIUM`) links to either new folder. Ask why the logs are duplicated instead of cross-linked and whether index or advisory links should be updated in the same change.
- **Plain ASCII logs encoded as `GIT binary patch`:** All four `.log` files contain only ASCII bytes (no NULs), yet the patch encodes them as binary patches, preventing inline diff review on GitHub. Check why git emitted binary patches and verify they commit as normal text blobs (not LFS or misclassified binary), and note the stray carriage returns and `xenstore-read` `\n` escapes in `e2e-vchan.log`.
- **Percent-encoded `%2D` in the `[original]` URL on both pages:** Both READMEs link to `proofs/xen__staging-rfc-e2e%2D2026-12-12/README.md` with only one hyphen percent-encoded. Ask why `%2D` is used instead of a plain hyphen (or a relative link to `../xen__staging-rfc-e2e-2026-12-12/README.md`, matching other standalone Xen proof pages in `proofs/`).
- **Missing links to the tested patches, test harnesses, and upstream status:** Neither page links to the actual patch diffs that were built and tested (the repository has broader patches in `patches/verified/` and narrower tested patches in `work/XK-e2e/kits/`), nor to the test harnesses (`hypfs_race.c`, `vchan_eagain_driver.c`, `w_hypfs2.sh`, `w_vchan5.sh`), nor does either page note how `EAGAIN` was induced (a competing thread draining a shared socketpair descriptor) or that neither fix was sent upstream to Xen.
- **Weak evidence details in both logs and the HypFS fold:** On the HypFS page, the collapsed `Error totals from the three builds` section only repeats `TOTAL_ERRORS=12215` and `TOTAL_ERRORS=0` from the table right above it instead of quoting the mismatch vs. `bad_rc` counts and sample swapped values that actually prove wrong values were returned; also, in `patched-debugy-e2e.log`, `guest_loglvl` was already `all/all` before `xenhypfs write /params/guest_loglvl all`, so the write check did not observe a state change on the debug build. On the vchan page, `e2e-vchan.log` shows `stolen_bytes=3999`, `domU_rx_bytes=18`, and an empty `domU_rx_text=` on the patched `EAGAIN` run even though the driver writes a printable marker, so it is worth verifying why those 18 bytes contained no printable characters.
- **Attribution consistency between the collapsed `Models used` table and the visible footer:** Confirm that leaving out the patch-kit preparation/review models from the visible `Written with AI assistance:` sentence (and omitting the earlier Claude Fable 5.2 check noted in `proofs/xen__staging-rfc-e2e-2026-12-12/README.md`) matches the repository's disclosure rule for standalone proof pages.

6. Sentences I skimmed or would have skipped:

From `proofs/xenproject__xen__hypfs-shared-path-buffer/README.md`:
- "Two early runs used a harness that deliberately supplied a bad path length in half its calls." (discarded runs that are not even in this folder)
- "Those runs are not part of these results." (same)
- "The test used that privilege in the control domain and did not cross a privilege boundary." (largely restates the previous two sentences)
- "KSM was on in the outer host and off in Xen dom0." (routine lab boilerplate)
- "These runs checked correctness, not timing or memory use." (routine KSM disclaimer)
- "The tests did not cover bare metal or Qubes OS packages." (already clear from the KVM + Ubuntu 24.04 + staging Xen environment line)
- "Written with AI assistance: Claude Opus 5.5 ran the tests, GPT 6.2 Sol checked the logs and wrote this page, and Gemini 4 Neon reviewed it." (standard trailer)

From `proofs/xenproject__xen__vchan-socket-proxy-read-size/README.md`:
- "The separate normal-use run checked the payload in both directions." (repeats the third row of the table directly above it)
- "The tests booted Xen `4.23-unstable` from staging at `fd1959f8f6f5`, built with GCC 13.3.0." (verbatim repeat of the first page)
- "Xen ran inside x86-64 KVM with an Ubuntu 24.04 control domain." (verbatim repeat)
- "KSM was on in the outer host and off in Xen dom0." (verbatim repeat)
- "These runs checked correctness, not timing or memory use." (verbatim repeat)
- "The tests did not cover bare metal or Qubes OS packages." (verbatim repeat)
- "Written with AI assistance: Claude Opus 5.5 ran the tests, GPT 6.2 Sol checked the logs and wrote this page, and Gemini 4 Neon reviewed it." (verbatim repeat trailer)

7. Neither README has a "Testing and verification" collapsed section—the test results, environment, and scope are already shown in the visible body under `## Concurrent read test` / `## Socket and transfer tests` and `## Environment and scope`. Of the collapsed sections that are present, I would skip `Error totals from the three builds` on the HypFS page because the table right above it already shows the same three totals and links directly to the logs; I would open `Stock proxy abort output` on the vchan page because the table only mentions `SIGABRT` and does not show the fortified buffer-overflow message; and I would open `Models used` only if auditing the disclosure line against the repo's attribution rules.
