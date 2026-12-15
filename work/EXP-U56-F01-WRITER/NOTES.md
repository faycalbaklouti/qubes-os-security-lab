# EXP-U56-F01-WRITER lane notes

writer model: anthropic/claude-opus-5-5 (writer gate: Fable 5.2 unavailable at start, family.note 2026-12-15T11:54:43Z)
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council (+ qubes-code-quality references/repos/xen.md, qubes-description-quality references/security-writing.md) 2026-12-15T11:56:41Z
guide read: xen 2026-12-15T11:56:41Z

## Resume (session 2)

writer model: Claude Opus 5.5 via ai-gateway-anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=ai-gateway-anthropic); the direct anthropic route is suspended until 2026-12-18 (attempt-1 transcript). council.py --author anthropic/claude-opus-5-5 so the pool's Opus 5.5 is excluded as a critic.
skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-code-quality (+ references/repos/xen.md, qubes-description-quality references/security-writing.md, tools/README.md) 2026-12-15T13:17:01Z
guide read: xen 2026-12-15T13:17:01Z
attempt-1 left: evidence/ (summaries, xen-devel Nov+Dec thread indexes, XSA index); its 8 xenbits gitweb files were the Anubis challenge page (7,475 bytes each) and were deleted.

## Duplicate check 2026-12-15T13:22:38Z: none found

- xen-devel: monthly thread indexes 2025-06 to 2026-12 (Dec up to msg01160), subjects grepped for FRED, ERETU, event data, cr2: only the FRED series (v1-v4, Aug 2025 to Mar 2026) and unrelated FRED fixes. marc.info body search "handle_eretu_event" and "ERETU", mail-archive.com search "handle_eretu_event": the series plus Andrew Cooper's "x86/fred: Send an EVENT_CHECK IPI on exit from NMI" (24 Jun 2026, NMI exit, entry-fred.S/entry.S, does not touch the event-data copy). lore.kernel.org and xenbits gitweb are Anubis-walled.
- XSA list (fetched now): through XSA-551, incl. 533, 534, 536-541 published 15 Dec 12:00; no FRED, ERETU or event-data advisory.
- xen.git (blobless clone, ls-remote): staging 217b999d4264 (moved from 3ddf525d3708 used by the verifier) still has the reversed line at traps.c:2552; stable-4.22 0de4c39a865c line 2578; stable-4.21 ae2d74419311 line 2576; RELEASE-4.22.0 d45d5687f144 line 2578. No commit since RELEASE-4.22.0 touches traps.c on stable-4.22.
- Introducing commit 99edc6c2a0f5 ("x86/pv: ERETU error handling", Andrew Cooper, 2025-08-13): tags RELEASE-4.22.0, RELEASE-4.22.1, 4.23-dev; backport 6ad825078ee9 in RELEASE-4.21.1..4.21.3. FRED default on AMD: 286059a3bbc7 ("x86/fred: Enable FRED by default on AMD systems").
- Support status: SUPPORT.md (staging, stable-4.22) has no FRED entry; docs/misc/xen-command-line.pandoc "fred": default true on AMD, false otherwise; "FRED is fully supported on AMD hardware. On Intel hardware it is still tech preview, and in particular not security supported."
- MAINTAINERS (staging) X86 ARCHITECTURE: M Jan Beulich <jan@xenproject.org>, M Andrew Cooper <andrew.cooper3@citrix.com>, M Roger Pau Monné <roger.pau@amd.com>, R Teddy Astie <teddy.astie@vates.tech>; F: xen/arch/x86/.
- Xen AGENTS.md at staging: unchanged since 5a6de28c70 (9 Dec), sha256 equals the finder's copy.
- tracker dc221b98 (13:14Z): no match in docs/submissions.md or the tree; JUDGE-QUEUE items/claimed/done/held: no match (13:18Z).

## Texts and checks (2026-12-15T14:24:12Z)

- Mail: planned/xen-fred-eretu-mail.txt. style-check --kind mail --repo xen-project/xen: 0 failures, 1 warning: S6 on the "Models used:" line, which must stay one physical line (the checker's model-name rule fails model names on any other line). Checked without --title: the subject follows Xen's component: summary form and has no tag by council decision (round 1); with --title the checker would FAIL on the missing tag. Subject 71 characters. Lines over 72 columns: the Subject header, two verbatim log lines indented 4+ spaces, the model line.
- Proof README: style-check --kind issue --sec: 0 failures, 3 warnings: W11 at the step that names the two test binaries and at the fix check that names the arm names (the reader types these names), S6 on the model line (one line). render_md.py --check: 0 errors, 0 warnings; desktop light render looked at (tables, folds, code blocks fine).
- Published-steps run of the dom0 test (13:43-13:47Z, this host, KSM on): fresh copy of the proof folder, Bochs 1a795b1c94c3 built by scripts/bochs-build.sh, XTF 453490df6f65 with the probe, first-set Xen images and two-guest initramfs (hashes equal to build/xen-arms.sha256 and build/xdom-inputs.sha256), step 6 as written: stock fred=1 FAILURE, 9 of 250,000 non-zero (5 kernel, 2 ASLR, 2 fixed); fixed fred=1 SUCCESS 0 faults; stock fred=0 SUCCESS 0 faults. Copied to verification/runs-published-steps/ with the same scrubbing.
- Proof folder scrubbing: lab paths, lane IDs (U56VER-DOM0V -> DOM0V, U56: -> XDOM:, U56-XDOM-END -> XDOM-END, incl. scripts and the grep pattern in bochs_run_multidom.sh), host names (-> emulation-host), boot IDs (-> <removed>). Left out: test-only .diff files and the verifier's build_xen_arms.sh (they carry the corrected line), Bochs configure/install logs, the verifier's internal notes. Scan for lab names, lane IDs, diffs and the corrected line: none.
- Council: plan round 1 blocking (2 valid; answered). Mail round 2 incomplete (GPT valid, both Gemini timed out; answered). README prose round 1 incomplete (0 valid). Mail round 3 and README round 2 started with the short context CONTEXT-texts-r3.md.
