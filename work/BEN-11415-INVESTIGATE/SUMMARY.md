# BEN-11415-INVESTIGATE summary

Task: root cause of QubesOS/qubes-issues#11415 (R4.4: thousands of `version_find_latest()` / `version_test_gt()` / `version_test_numeric()` deprecation warnings during `qubes-dom0-update`), plus the fix plan and an R4.4 test setup for the writer lane BEN-11415-FIX. Analysis only: no patch, no PR, no post, no queue item.

## Result

- **Cause:** anti-evil-maid's `/etc/grub.d/19_linux_xen_tboot` (QubesOS/qubes-antievilmaid `c085d77`, lines 220-222 and 233-234) still sorts Xen images and kernels with `version_find_latest`. GRUB 2.12, which R4.4 dom0 ships, deprecated that helper with a warning on every call (upstream `e7a83196`) and removed it after 2.12 (`04d2a50f`). linux-pvgrub2, named in the issue title, isn't involved.
- **Why thousands:**
  - Calls per run are quadratic: with 3 Xen files (`.config` and the symlink count) and ben's 5 kernels, that is 18+51+33 = 102 lines per run.
  - ben's transaction ran `grub2-mkconfig` twice (xen-hypervisor `%postun`, kernel `%posttrans`).
  - dnf5 reprinted each scriptlet block on every redraw because the block was taller than the terminal: 42 copies, 4,284 lines.
- **Reproduced** on a private R4.4 lab in five ways:
  - installing anti-evil-maid through `qubes-dom0-update`;
  - ben's trigger, a kernel reinstall through `qubes-dom0-update`;
  - one `grub2-mkconfig` run on the real `/boot` (9/15/6);
  - a fixture `/boot` with ben's 5 kernels: 18/51/33, and all 155 lines identical to the last copy in ben's log;
  - a stock dom0 without AEM, which prints 0 warnings.
- **Fix shape:** port GRUB upstream `32d97497` (20_linux_xen, "Fix quadratic algorithm for sorting menu items") to `19_linux_xen_tboot`: sort both lists once, then two `for` loops. Two findings the writer must handle:
  - `version_sort -r` is silently ignored by GRUB 2.06's `version_sort` (R4.2 and R4.3, checked on a real R4.3 dom0: it sorted oldest first), and AEM's main CI builds r4.2 and r4.3 packages. So I recommend `version_sort | tac`.
  - The Xen order changes for the `xen-4.22.gz` symlink alias, to the order GRUB 2.12's own `20_linux_xen` already uses on R4.4. Kernel order is unchanged.
- **Extra reason:** with the helpers removed from the library (GRUB 2.14), `grub2-mkconfig` on an AEM system exits 127 and writes no config (library-level simulation in the lab).

## Deliverables (on aws, `R/BEN-11415-INVESTIGATE/`, R = `/srv/qubes-lab/runs/completion-20261212`)

| Path | Content |
|---|---|
| `ANALYSIS.md` | root cause with permalinks, reproduction traces, fix shape in words, risks, test plan with exact commands, lab recreation |
| `logs/` | ben's log copy and per-block analysis, fixture comparison, R4.3 order test, build log, pty typescripts, 80×24 terminal replays and renderings, step logs, lab boot log |
| `logs/dom0/` | all dom0 outputs: stock run, `regress.sh` before/before2/ctrl configs and stderr, order tests, GRUB 2.14 simulation |
| `tools/` | `boot-b11415.sh` (now takes a lab name), `build-aem.sh` (spec build in a Fedora 41 container, verified to reproduce the shipped script byte for byte), dom0 harness (`counts.sh`, `make-fixture.sh`, `regress.sh`, `compare.sh`, `step-b-install-aem.sh`, `step-c-install-build.sh`, `step-e-kernel-reinstall.sh`, `order-test.sh`, `grub214-sim.sh`), `r43-order.sh`, `replay.py`, `render.py` |
| `STATUS` | one line, written last |

No proof-for-publish folder: there is no fix yet. The writer lane's proof needs the after-runs from ANALYSIS.md section 8.

## Model record (from this session's transcript)

Every assistant message in this session came from Claude Opus 5.5 (`claude-opus-5-5`). The first 7 messages (setup, skill loading, duplicate check, first warning counts) went over the `anthropic` provider route. After a provider failure, the retry engine moved the session to the `ai-gateway-anthropic` route for the rest (45 messages when checked, before the final write-up). No refusal-fallback model answered, and no Gemini or Fable model took part.

| Step | Model |
|---|---|
| Finding: log analysis, root cause, upstream history | Claude Opus 5.5 (anthropic, then ai-gateway-anthropic) |
| Verification: R4.4 lab reproduction, R4.3 order test, build-path check, GRUB 2.14 simulation | Claude Opus 5.5 (ai-gateway-anthropic) |
| Test tools and harness (internal) | Claude Opus 5.5 |
| Patch | none (writer lane, Claude Fable 5.2) |
| Review | none in this lane |
| Text | ANALYSIS.md and SUMMARY.md (internal lane notes) by Claude Opus 5.5; no submission text prepared |

## Duplicate check

- `tracker/docs/submissions.md`: no item about GRUB deprecation warnings, `19_linux_xen_tboot` or #11415. Our only anti-evil-maid items are QubesOS/qubes-antievilmaid#49 (label validation) and QubesOS/qubes-issues#11382. #49 touches only `90anti-evil-maid/*` and `sbin/*` and has no review or comment (snapshot of 15 Dec 00:28 UTC), so nothing is owed there first and there is no overlap.
- JUDGE-QUEUE (items, claimed, done, held): nothing for 11415, pvgrub or `version_find_latest`. Its anti-evil-maid hits are the kind-sweep items for #49 and #11382.
- GitHub, anonymous: `repo:QubesOS/qubes-antievilmaid version_find_latest` has 0 results; `version_find_latest deprecated org:QubesOS` finds only the issue itself; the issue has 0 comments and no linked PR. Open items in qubes-antievilmaid are #49 (ours) and #22 (SINIT warning).
- So nothing duplicates this. The fix is non-security. The PR was asked for by a maintainer (ben in the status room, 14 Dec 23:53 UTC: "Attempt to just fix the issue and open a PR."), so whether it goes out is the orchestrator's call under the stop on non-security submissions.

## Lane notes

- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T00:01Z (no compaction in this session)
- guide read: qubes-linux-pvgrub2, qubes-grub2 2026-12-15T00:01Z; qubes-antievilmaid 2026-12-15T00:26Z; qubes-builderv2 (build commands only) 2026-12-15T00:33Z
- style-check: not run. This lane prepared no PR, issue, comment, commit message or mail text, so there is no FAIL or WARN to answer. The writer lane runs it on its texts.
- Labs:
  - Private lab `b11415` on aws4 (dom0 boot_id `df3e15fc-a029-4bc6-80a9-50d5f536f28e`, host boot_id `f5499e3c-8777-430a-b19c-e05bdad32330`), booted after `CAPACITY OK`. Removed at 00:39 UTC: QEMU stopped, mux stopped, `/srv/e2e/b11415` deleted, capacity back to 3/5.
  - The shared R4.3 lab (aws4-lab-dom0, boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`) ran a read-only string test with no package swap and no qube. Its two files were deleted afterwards.
  - No qube was created anywhere.
- Logs contain the throwaway lab's LUKS UUID and dom0 device names. aws host names and IPs were replaced (`aws4-host`). Scrub again before anything is published.

## Not tested, or outside this lane

- AEM's TXT/tboot boot and sealing: needs Intel TXT and TPM hardware. ANALYSIS.md section 5 explains, as an inference, why the alias order change shouldn't change measurements.
- The qubes-builderv2 build path. I verified the spec build path instead.
- No install of AEM on R4.3. The R4.3 evidence is a string-level sort test on a real R4.3 dom0.

## Follow-ups for the tracker (not this PR)

- AEM generates bogus "Xen 4.22.0.config" boot entries, because its Xen filter keeps `*.config`.
- `qubes-vmm-xen-unified` `25_unified_xen_linux` line 186 has the same deprecated call. It isn't shipped yet and would fail with GRUB 2.14.
- AEM main has no devel (R4.4) CI job.
- dnf5 repeats tall scriptlet output on every redraw (upstream dnf5#1611 is related).
