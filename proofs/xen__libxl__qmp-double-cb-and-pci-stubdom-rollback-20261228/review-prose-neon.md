# Independent Cross-Family Prose & Mail Review: W10-3-02 & W10-3-01 (`libxl_qmp.c` & `libxl_pci.c`)

- **Reviewer model**: `ai-gateway/gemini/gemini-4-neon` (cross-family against Claude Sonnet 5.5 / 5.6 prose writer)
- **Date**: 2026-12-28
- **Scope**: Strict read-only factual, provenance, policy, formatting, and mechanical-check review of `/work/prose/` (`mail-a-subject.txt`, `mail-a-body.txt`, `mail-b-subject.txt`, `mail-b-body.txt`, `issue-a-title.txt`, `issue-a-body.md`, `issue-b-title.txt`, `issue-b-body.md`, `README.md`, plus staged `patches/`, `logs/`, and `tests/`) against `SUMMARY.md`, `review-gemini-neon.md`, `triage-w10-3.json`, the five lane transcripts, both peer-thread transcripts, local git repos, and upstream GitHub commit permalinks.
- **Verdict**: **`CHANGES_NEEDED`**

No reviewed file was edited, no subagents were spawned, and nothing was pushed, mailed, or posted externally.

---

## 1. Blocking Issues (Must Fix Before Approval)

### B1. Inverted description of Patch A in `mail-a-body.txt` (line 70) and `issue-a-body.md` (line 95)

Both texts state the exact opposite of what Patch A (`tools/libs/light/libxl_qmp.c`) actually does:

- `mail-a-body.txt:70`:
  > `The proposed fix calls the callback only when no command is pending.`
- `issue-a-body.md:95`:
  > `The fix calls the callback only when no command is pending, and changes 9 lines.`

**Verified ground truth (`patches/staging/0001-libxl-don-t-call-the-libxl__ev_qmp-callback-twice.patch`, tree `5fec872c1cd13b52fe5ef1ac912be897ea4c6714`):**

```c
    /* No command is pending when connected, its callback already ran */
    connected = ev->state == qmp_state_connected;

    /* On error, deallocate all private ressources */
    libxl__ev_qmp_dispose(gc, ev);

    /* And tell libxl__ev_qmp user about the error */
    if (!connected)
        ev->callback(egc, ev, NULL, rc); /* must be last */
```

And Patch A's commit message reads: *"Only call the callback when the ev isn't Connected, that is when a command is pending."*

Patch A skips the callback when no command is pending (`qmp_state_connected`) and calls it **only when a command is pending**. Writing "only when no command is pending" describes the bug as the fix.

**Required fix:** Change both sentences to state that the fix calls the callback **only when a command is pending** (or stops calling the callback when no command is pending). (`README.md` does not contain this inversion.)

### B2. Inverted attacker-escape antecedent in `issue-a-body.md` (line 89)

- `issue-a-body.md:89`:
  > `Grounds for the security label: the attacker controls the QEMU in the device-model stubdomain, for example after escaping from it.`

Because the preceding noun phrase is "the QEMU in the device-model stubdomain", "escaping from it" reads as escaping *from QEMU/the stubdomain* to control QEMU. Compare `README.md:19` ("after escaping from the guest") and `issue-b-body.md:108` ("controls the device-model stubdomain, for example after escaping from QEMU in it").

**Required fix:** Reword to `"the attacker controls the QEMU in the device-model stubdomain, for example after escaping from the HVM guest into QEMU"` (or `"after compromising QEMU from the HVM guest"`).

---

## 2. Required Update on Revision

### R1. Update `"Review of the text"` in `README.md` (`## Models used`, line 224)

`README.md:224` currently lists `| Review of the text | None yet. |`. On the revised pass, update this row to record the cross-family prose review by Gemini 4 Neon (round 1 `CHANGES_NEEDED` and the re-review) accurately alongside any revision reply count for Claude Sonnet 5.5/5.6.

---

## 3. Non-Blocking Polish Recommendations

1. **Direct patch file links / filenames in mails and issues:**
   - `mail-a-body.txt:74` and `mail-b-body.txt:84` say `"The file is in patches/staging in the proof folder"` without naming the exact patch filename (`0001-libxl-don-t-call-the-libxl__ev_qmp-callback-twice.patch` / `0001-libxl-revoke-stubdomain-access-when-a-PCI-add-fails.patch`) or providing the direct `blob/PROOF_COMMIT_SHA/.../patches/staging/...` URL. Adding the direct URL (and linking directly to each patch file in `issue-a-body.md:95` and `issue-b-body.md:116`) saves reviewers a click.
2. **Full URL for `#9971` in `mail-b-body.txt` (line 18):**
   - `mail-b-body.txt:18` uses GitHub shorthand (`QubesOS/qubes-issues#9971`) in a plain-text email to Xen maintainers; replacing it with `https://github.com/QubesOS/qubes-issues/issues/9971` works directly in mail clients.
3. **Brief summary length in `issue-b-body.md` (line 7):**
   - `issue-a-body.md` Brief summary is 4 sentences / 60 words; `issue-b-body.md` Brief summary is 4 sentences / 67 words (slightly above the 2-3 sentence / ~30-60 word guideline, though still concise). Tightening by ~10 words while keeping all four security-ground slots, no-booted-host honesty, and Xen reporting status is optional polish.
4. **Key verbatim before/after trace lines in Xen mails (optional):**
   - `mail-a-body.txt` and `mail-b-body.txt` summarize the ASan UAF and permission-leak results accurately in prose and link the proof folder. If sent as patch cover letters, quoting the 4-6 decisive verbatim before/after lines is helpful per `AGENTS.md` 6a (not required by this lane brief).
5. **Pre-filing gate reminder (outside prose drafting):**
   - Both `triage-w10-3.json` and `review-gemini-neon.md` note that live Qubes OS 4.3.2 / `xenlab` reproduction remains open before upstream filing. The prose itself is completely honest about harness-only verification and makes zero live-host claims.

---

## 4. Detailed Verification Ledger (All Passing Checks)

### 4.1 SHAs, Trees, Patch Checksums, and Upstream Source Versions

| Claimed item | Verified value | Result |
|---|---|---|
| `xen-staging` base | `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`, tree `f54854de970af2109162b5982bdf8193febff55a` (`AuthorDate` 11 Dec 2026 +0100, `CommitDate` 12 Dec 2026 UTC) | PASS |
| `xen-staging` 28 Dec (`17b2986de0f6`) | `libxl_qmp.c`, `libxl_pci.c`, `libxl_internal.h` byte-identical to `fd1959f8f6f5` | PASS |
| `xen-4.19.6-qubes` base | `ef003c89764b79e83dd85dc6e383e3c077a75bc5`, tree `a5990739cde88b65a2ed4cb8177a464a21b4ec83` | PASS |
| Patch A (staging) | commit `02d47d1aee3631349f1bed8ae0e7df4a80c0fda8`, tree `5fec872c1cd13b52fe5ef1ac912be897ea4c6714`, 9 lines, SHA-256 `63087491d09f1779072ab54498c5b4154944d00a7884f4956e08ae3c5a7852e4` | PASS |
| Patch B (staging) | commit `ed29a82d35d6ff9ca0d1d1610cb4e9f9515d74aa`, tree `99c7b8cf4b8cbdbc7144ebc3670cae391fa30ecd`, 49 lines, SHA-256 `7504f6b4333a0db3e21cbcdd2aee9cd631f33e6c1d765ad8b983acbd8c8f005a` | PASS |
| Combined staging (`w10-3-ab`) | commit `85b02087ea0dde81da96c057b08f4a216db918ba`, tree `20681eeb480e609d31672cdfe53f35623caab0b6` | PASS |
| Patch A (qubes-4.19.6) | commit `10eda3da6ae08426b5177d747a4b3bb516e4453b`, tree `d786267a16282bd4707abe9bbbb86338ee9f18aa`, SHA-256 `033d25e082d8b7c563a3224e19bd9966a7ad2d0fe6ee5466fd03dc0378d3e69f` | PASS |
| Patch B (qubes-4.19.6) | commit `583f2063dc789191d6a84ca2fe21cb94bcba6a89`, tree `6f3323aefae1706594901f7f1d8480435fa7ccaa`, SHA-256 `56c2f13bba76588ba9cf113ee0ae51fffb09eb1e7f397ca796b075caf7ef5470` | PASS |
| Combined qubes (`w10-3-ab`) | commit `22181e7e2ee2b5cd50303cf8efc7776c35b89831`, tree `94e916734f4b33196d6475e77f21e456c3c4f9f1` | PASS |
| Xen `RELEASE-4.22.1` | `fca4befacbcc427a9f123ca5135ae43f199883e8`; `libxl_qmp.c` and `libxl_pci.c` byte-identical to `fd1959f8f6f5` | PASS |
| Xen `RELEASE-4.22.0` | `d45d5687f1441495f4ee20d5e9940066c5fa5beb`; `libxl_qmp.c` and `libxl_pci.c` byte-identical to `fd1959f8f6f5` | PASS |
| Xen `RELEASE-4.19.6` | `54ee7c511ae7f5cac195cce271564a1a339ae99a`; `ev->callback(egc, ev, NULL, rc)` at exact line 1445 in both upstream 4.19.6 and Qubes 4.19.6 | PASS |
| Historical commits & tags | `a40e753fa1fe` in `RELEASE-4.12.0`; `0f4fd6b6d805` in `RELEASE-4.17.0`; `24d568bab31e` and `11db56f9a629` verified | PASS |
| Qubes packaging versions | `qubes-vmm-xen@60777e871b5a` = `4.19.6-9` (adds 4 hypervisor patches `0511`-`0514`, none touching `libxl`); `main` = `4.22.1-1` | PASS |
| External references | `qubes-issues#9971` (10 retries + `rc -9`), `#11451`, `#11455`, `#11457`, `#1659`, XSA-476 (`CVE-2025-58149`), Xen `SUPPORT.md:259-266`, `vchan-socket-proxy` in upstream Xen | PASS |

### 4.2 Inline C Snippets & GitHub Permalinks

All five fenced C snippets in `issue-a-body.md` and `issue-b-body.md` were compared character-for-character against raw `xen-project/xen` at `fca4befacbcc427a9f123ca5135ae43f199883e8`:
- `issue-a-body.md`: `libxl_pci.c#L1157-L1173` (exact match), `libxl_qmp.c#L1488-L1499` (exact match), plus verified line links `libxl_internal.h#L481`, `libxl_internal.h#L1121`, `qubes-core-admin@8e45f31d.../qubes/ext/pci.py#L462-L477`, `qubes-core-admin@8e45f31d.../templates/libvirt/xen.xml#L195-L200`, `libvirt@35ef52c5.../src/libxl/libxl_driver.c#L3114`.
- `issue-b-body.md`: `libxl_pci.c#L1593-L1599` (exact match), `libxl_pci.c#L1346-L1359` (exact match), `libxl_pci.c#L1706-L1721` (exact match), plus verified line links `libxl_pci.c#L1401`, `libxl_pci.c#L2041-L2097`, `qubes-vmm-xen@60777e87.../0607-libxl-add-pcidevs-to-stubdomain-earlier.patch#L139-L155`.

### 4.3 Harness Results, Decisive Excerpts, Scrubbing, and Relative Links

- **690-run matrix (`logs/determinism.txt`, `logs/results.md`, all 230 staged `.log` files):** verified `8/23` pass on `base`, `13/23` on `fixA`, `14/23` on `fixB`, `16/23` on `fixB2`, `23/23` on `fixAB` on both `staging` and `qubes`; 23 scenarios x 10 variants x 3 runs = 690 deterministic runs.
- **Decisive excerpts:** every quoted log line in `issue-a-body.md`, `issue-b-body.md`, and `README.md` matches the staged files in `prose/logs/` verbatim.
- **Wait-timeout numbers:** verified `elapsed_ms 60000 -> 70000`, `s1_perms_match_before 0 -> 1`, and retained backend entry across both `stubdom-leak-wait-timeout` and `-empty-stub` on both trees.
- **Scrubbing & leak scan:** regex scan across all 271 files under `prose/` (texts, patches, logs, tests) found **0** internal IDs (`W10-3*`, `X44-*`, `XV-025`, `XL-031*`), **0** lab hostnames/paths (`build-host`, `test-host`, `deep-races-20261227`, `/srv/`), **0** `Signed-off-by:` or `Co-authored-by:` trailers in staged patches or mails. Verified exact scrubbed count: 30 of 230 matching harness logs and 9 staged scripts/headers carried the lab path prior to scrubbing; `libxl_fork.c:692` verified on both trees; `gcc 13.3.0` and `clang 18.1.3` verified; PROSE lane `diff -r` verification confirmed in transcript.
- **Relative links & referenced scripts:** all 13 relative Markdown links in `README.md` and all scripts referenced in `# How to run` (`tests/prep-tree.sh`, `tests/export-variant.sh`, `tests/build-libxl.sh`, `tests/harness/build.sh`, `tests/harness/run-tests.sh`, `tests/compile-check.py`, `tests/determinism.py`, `tests/collect-evidence.py`) exist under `prose/` and are executable.

### 4.4 Model Provenance Audit (Actual Transcripts)

| Lane / Peer Thread | Transcript Reality | `README.md` `## Models used` | Result |
|---|---|---|---|
| `HUNT-W10-3-LIBVIRT-XEN-QUBES-20261228` | `openai/gpt-6.3-astra`: 4 cybersecurity-risk errors (0 output); `gemini-4-neon`: 53 replies (52 toolUse + 1 stop) | Matches exactly | PASS |
| `TRIAGE-W10-3-20261228` | `gemini-4-carbon`: 30 replies (29 toolUse + 1 stop), no fallback | Matches exactly | PASS |
| `FIX-W10-3-XEN-LIBXL-20261228` | `claude-sonnet-5-6`: 1 toolUse + 2 HTTP 503 errors (both routes); `claude-sonnet-5-5`: 239 replies (237 toolUse + 2 stop) | Matches exactly | PASS |
| Harness peer (`libxl-harness-neon`) | `gemini-4-neon`: 63 replies (58 toolUse + 5 stop) | Matches exactly | PASS |
| Review peer (`libxl-patch-review-carbon`) | `gemini-4-carbon`: 53 replies (50 toolUse + 2 stop + 1 aborted) | Matches exactly | PASS |
| Refused harness task (`st_01a2bda6`) | `gpt-6.3-astra` -> `gpt-6.2-astra`, error, `27.89s`, `tools:0` | Matches exactly ("28 seconds") | PASS |
| `REV-W10-3-NEON-20261228` | `gemini-4-neon`: 29 replies (28 toolUse + 1 stop), no fallback | Matches exactly | PASS |
| `PROSE-W10-3-XEN-LIBXL-20261228` | `claude-sonnet-5-6`: 1 toolUse + 2 HTTP 503 errors; `claude-sonnet-5-5`: 183 replies (182 toolUse + 1 stop) | Matches accurately | PASS |
| Prose review (`REV-PROSE-W10-3-NEON-20261228`) | Currently `None yet.` | Update after revision (R1) | UPDATE |

### 4.5 Xen Mail & Qubes Issue Format Checks

- **Xen mails (`mail-a-body.txt`, `mail-b-body.txt`):**
  - Both open with explicit NO EMBARGO statement and public proof-repo link (`PROOF_COMMIT_SHA`).
  - Zero `Signed-off-by:` trailer lines; both explicitly explain anonymous AI-assisted RFC status without `Signed-off-by:`.
  - Wrapping: every body paragraph line is `<= 72` columns except line 3 (144-char URL) and the final single-line `Written with AI assistance:` disclosure (164 chars, intentionally kept on one line because `style_check.py:269-289` validates `BODY_DISCLOSURE` per line and fails on wrapped model names). `mail-a-subject.txt` is 70 chars; `mail-b-subject.txt` is 75 chars.
- **Qubes issues (`issue-a-body.md`, `issue-b-body.md`):**
  - Exact 6 official `QubesOS/qubes-issues` headings in canonical order on both.
  - `[sec:low]` title suffixes on both (`issue-a-title.txt`, `issue-b-title.txt`), Minor bug report framing, clear 4-slot security grounds, honest harness-only scope, explicit Xen reporting status (`Reported to security@xenproject.org on 2026-12-28 with no embargo` + `No downstream qubes-vmm-xen PR is open`).
  - Explicit distinction of `W10-3-01` from `QubesOS/qubes-issues#11455` (and `W10-3-02` from `#11451`).
  - Placeholders consistent across all files (`PROOF_COMMIT_SHA` in mails and issues; `ISSUE_A_NUM` and `ISSUE_B_NUM` in `README.md`; zero stray `TODO`/`TBD`).

### 4.6 Independent `style-check` and `render_md.py --check` Runs

All commands executed independently in this session:

- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind mail prose/mail-a-body.txt` -> `result: 0 failures, 0 warnings` (`rc=0`)
- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind mail prose/mail-b-body.txt` -> `result: 0 failures, 0 warnings` (`rc=0`)
- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues --title "A failed QMP connection during PCI hot-attach can make libxl use freed memory [sec:low]" prose/issue-a-body.md` -> `result: 0 failures, 0 warnings` (`rc=0`)
- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues --title "A failed PCI hot-attach leaves the stubdomain with access to the device [sec:low]" prose/issue-b-body.md` -> `result: 0 failures, 0 warnings` (`rc=0`)
- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue prose/README.md` -> `result: 0 failures, 0 warnings` (`rc=0`)
- `python3 /srv/lanes/tools/render_md.py --check prose/issue-a-body.md` -> `0 errors, 0 warnings` (`rc=0`)
- `python3 /srv/lanes/tools/render_md.py --check prose/issue-b-body.md` -> `0 errors, 0 warnings` (`rc=0`)
- `python3 /srv/lanes/tools/render_md.py --check prose/README.md` -> `0 errors, 0 warnings` (`rc=0`)

---

## 5. Verdict

**`CHANGES_NEEDED`** — fix B1 (inverted Patch A description in `mail-a-body.txt:70` and `issue-a-body.md:95`), B2 (garbled escape antecedent in `issue-a-body.md:89`), and R1 (`README.md` `Review of the text` row), then re-run `style-check`, `render_md.py --check`, and cross-family re-review.
