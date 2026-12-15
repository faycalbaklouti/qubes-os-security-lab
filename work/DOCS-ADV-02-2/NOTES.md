skills loaded: clear-human-communication qubes-description-quality (with references/doc-style.md) qubes-submission-council qubes-code-quality 2026-12-14T19:47:45Z (no repository guide exists for the tracker itself)
host aws2 boot_id f5499e3c-8777-430a-b19c-e05bdad32330; lab host boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725
base commit 9ea408293bd89471c9e111aab08d9a2ab1bb94af

## Checkpoint $(date -u +%FT%TZ)
- Council round 1 (plan) blocked: 11 points. RESPONSES.md written in /srv/lanes/council/DOCS-ADV-02-2/round-1/. PLAN.md is version 2. Round 2 (plan v2 + pages 24, 25) started.
- Pages rewritten so far: 24 (one finding), 25 (several findings). Both: style-check 0 FAIL, render --check 0 errors.
- Design (v2): symptom title; lead (what breaks, who, what to do); status paragraph built per page (project-sourced grounds only: DoS = XSA tracker page, in-VM = QSB-119, firewall leak = doc Data leaks page; otherwise tracker placement as ours); Summary table (one finding) or Findings table (several, max 3 columns, rows link to sections); sections What to do / Who is affected / Fix / Technical details / How it was verified / Code execution (1-2 bounded sentences + fold) / Corrections (only if any) / Records (fold); last line Models used.
- Two layers on multi-finding pages: visible plain summary per finding (max 2 code spans per sentence), fold "Technical details: finding IDs, functions, files and line numbers" with the exact identifiers.
- Checker facts: audit IDs like M1-02 and W2-4-08 FAIL everywhere (folds too) -> remove, list in SUMMARY; model names FAIL outside folds (also in link targets) -> such links only inside folds, names only in Models line; 'nested lab' FAIL -> rephrase; "deterministically", "underscore", "Separately" warn.
- Anchors into pages of sibling lanes (49, WORKAROUNDS, not-sent accounting) replaced by page link + topic words. No incoming anchors exist.
- Helpers in /srv/lanes/DOCS-ADV-02-2: factdiff.py, claims.py, refs_scan.py, models_scan.py, montage.py, tiles.py; eval JS helpers chk(n), claims(n), render(n), rd(n,a,b), rdTails(n), st(...refs), subgrep(pattern).
- Models line still needs ", text review by <council critics>" appended on every page before the first prose round.

## Checkpoint $(date -u +%FT%TZ)
- Council round 2 (plan v2 + pages 24, 25): blocking, 12 points (Opus 5, Neon 3, Carbon 4; GPT returned no review). RESPONSES.md written in round-2. PLAN.md is version 3 (final for writing). Plan rounds end here; next council rounds are prose rounds on docs.patch.
- Pages done (all checks run): 24, 25, 26, 27, 28, 29, 30. Page 27 has 3 checker FAILs inside a verbatim trace block (audit ID in the trace text): exempt, to be reported.
- Rules added after round 2: status paragraph uses only project grounds (DoS = XSA tracker, not for hypervisor memory corruption; in-qube = QSB-119, not for code meant for untrusted cross-qube input; dom0-only input; maintainer-stated trusted provider; code not shipped). Otherwise the tracker's own placement. No "Data leaks" ground. "our title tag" for [kind:priority]; maintainers' P: label separately.
- Code execution section: name what the review's component list covers and which findings of the page it doesn't name; one fold per proof.
- Corrections: dated corrections + refuted/retracted/withdrawn list, visible.
- Upstream: match every finding/repo against docs/submissions.md, the manifest and the not-sent accounting (not only URLs in the old page). Carbon's list: page 33 (qubes-issues#11380, #11381, qubes-video-companion#48, #49, img-converter#27), 34 (Whonix/onion-grater#15, #16, anon-gw-anonymizer-config#10, #11, Kicksecure/sdwdate#60), 43 (qubes-issues#11356, qubes-gui-daemon#196, #201), 44 (Whonix/whonix-firewall#21, #22, Whonix/qubes-whonix#10, #11).
- Models line: third pass = Claude and Gemini, versions not recorded; fourth pass (pages 26-31) = Gemini 4 Neon; verified patches of 3 Dec were reviewed by Gemini 4 Neon (80-patch review); h07/h08-01 repaired by Claude Opus 5.5, re-reviewed by Gemini 4 Carbon. Append ", text review by <critics>" before the prose round.
- Tools: reflinks.py converts long links in table cells to reference style (run after writing each page); factdiff.py and claims.py resolve them; claims.py --reverse lists new sentences without a counterpart; prov.py <tokens> finds model names near patch IDs.
- Official XSA verdicts (qubes-os.org, checked 14 Dec): XSA-547, 548 (post of 2026-12-11) and XSA-549, 550, 551 (post of 2026-12-12): "Denial of service only". XSA-544/546: QSB-129. XSA-543: QSB-126.

## Checkpoint $(date -u +%FT%TZ)
- Pages rewritten and checked (style 0 FAIL / 0 WARN, render --check clean): 24-26, 28-37. Page 27: 3 FAILs inside a verbatim trace block only (exempt).
- Frontier pages (32-35): finding by Gemini 4 Carbon (verifier records say "opposite family to gemini-4-carbon"), verification by Claude Opus 5.5, patch review by Gemini 4 Carbon + Opus 5.5; patch author not named. Page 36: finder not named; reviews Gemini 4 Carbon, Opus 5.5, Fable 5.2; Opus proposed the Apply+OK fix. Page 37: reviews Gemini 4 Carbon, Opus 5.5, Fable 5.2; finder/patch author not named.
- Facts corrected so far (for SUMMARY): 24 (CAP_NET_RAW already there; PR #714 state+tag wording), 25 (upstream items added: qubes-mgmt-salt-dom0-qvm#43, qubes-desktop-linux-xfce4#39, split-gpg2#43, whonix-firewall#21/#22, qrexec #261/#256, issues 11377/11331/11399; "verified live" narrowed to ring size), 26 (XSA-548 official verdict "Denial of service only" added), 27 ("no RPM rebuild / live setuid execution" out of date: proof QubesOS__qubes-gui-daemon__191 of 12 Dec), 28 (privcmd RFCs mailed 12 Dec; evtchn RFC), 31 (gui-daemon#200, vmm-xen#224; patch number 0609 on release4.3 = 0607 on main), 33 (issues 11380/11381, video-companion#48/#49, img-converter#27), 34 (onion-grater#15/#16, anon-gw#10/#11; live test in PR#16; 210.137.0.8 example described in words), 35 (PR#24 bare-metal test), 36 (qubes-issues#11395), 37 (S1B-01 "source-confirmed only" vs Trace 48 booted proof reconciled; VT-d series, pvgrub2 to grub-devel).
- Could not map: manifest's "s1/00NN" statuses to page 37's patch numbers (numbering differs) -> page links the manifest instead of per-patch states.
- Possible stale statement elsewhere (not my file): manifest "Open items: Cross-qube HS_DESC observation in onion-grater has no fix" vs PR onion-grater#16 second commit.

skills loaded: clear-human-communication, qubes-description-quality (+references/security-writing.md), qubes-submission-council 2026-12-14T21:49:18Z (after context compaction; PLAN.md version 3 re-read)

model route: from page 39 checks onward the session runs on ai-gateway-anthropic/claude-fable-5-2 (retry engine moved it from anthropic/claude-fable-5-2; same model, other route) 2026-12-14T22:05:23Z
