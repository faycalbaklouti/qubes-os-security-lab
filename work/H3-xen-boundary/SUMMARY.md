# Lane H3: eight published Xen fixes checked against current Xen

Checked on 12 December 2026 against xen.git staging `fd1959f8f6f5` and the
stable branch tips after `git fetch` (4.19: `43da705865`). Nothing was sent
and nobody was contacted. The disclosure route changed during the lane:
everything is public, so the output is public RFC kits and `publish/` notes
instead of private drafts (`security-drafts/` is empty on purpose).

| Item | Verdict | Reason | Evidence tier |
|---|---|---|---|
| p1/0001 vPIC poll race | SEND_RFC, Cc security@ | HVM guest with 2 vCPUs can reach a release-build `BUG_ON` | harness on real code (replayed interleaving) + disassembly + builds; race not hit on booted Xen |
| 11327-02 vcpu time area | SEND_RFC, Cc security@ | unlocked write through another vCPU's time-area mapping; stale write, wider effect not shown | source reading + builds |
| p1/0013 MSI-X descriptor | SEND_RFC, Cc security@ (lowest confidence) | RCU-only list walk vs `list_del()` + `xfree()`; needs MSI-X passthrough | source reading + builds; patch not run |
| 11327-09 grant table | PUBLIC_BUG, kit to xen-devel only | `-EPERM` hits `ASSERT_UNREACHABLE()`: debug builds only (5.1 step 1). Read-only guard half: effect stays in the guest, dropped | source reading + builds |
| 11327-03 compat memory | FIXED_UPSTREAM | XSA-550, `5bbc5247c3fb` | upstream commit |
| 11327-05 PV soft interrupt | FIXED_UPSTREAM | XSA-551, `2bd1a40c2a34` | upstream commit |
| 11327-08 L1 superpage part | HOLD | foreign-ref leak refuted by `p2m_is_special()` guards; what is left needs device-model privilege and stays in the domain | source reading |
| h10-02 physmap M2P race | HOLD | interleaving possible, but no harm to Xen or another domain found | source reading |

XSA-550 and XSA-551 credit an AMD scan and Anthropic's OSS-Scanner. The audit
found the same bugs earlier but never reported them, and must not claim them.

Mailed RFCs of 11 December: hvm-mmio is superseded by XSA-549
(`0822fd6794ae`); ioreq and pt_irq are not (both diffs still apply). Draft
reply in `publish/followups.md`.

Tracker edits proposed (not made): reduce advisory 00c for 11327-02 and
11327-09, mark 11327-03/-05 as fixed by XSA-550/-551 without claiming credit,
relabel advisory 22 (h10-02) as "no security impact demonstrated", correct
the 11327-08 text about foreign mappings.

Limits: no booted-Xen test in this lane (the lab must not be crashed, and
`dom0-exec-locked.sh` returned no output twice). arm64 not built (no cross
compiler). The texts did not go through the Opus 5.5 prose pass because this
session has no subagent tool; do that before mailing.

Files: `verdicts.json`, `kits/01..04/` (patch with note below `---`,
`recipients.txt`, `VERDICT.md`), `publish/*.md`, `harness/vpic/`, `logs/`.
Branches `h3/vpic`, `h3/time`, `h3/gnttab`, `h3/msix`, `h3/all` live in the
lane worktree `xen/`.
