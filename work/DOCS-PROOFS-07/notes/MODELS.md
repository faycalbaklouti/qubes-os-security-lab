# Model record used for the last line of each page

Source: RESUBMIT-ATTRIB/attribution.json on the lab host (generated 2026-12-14T14:51Z), which counts assistant messages per model in each session, and the lane summaries it quotes.

| Proof folder(s) | Test lane | Model that ran the tests | Evidence |
|---|---|---|---|
| gui-daemon 191, 193, 195, 196, 197, 198, 199, 200 | L2-e2e-gui | Claude Opus 5.5 (share 1.0) | attribution.json: "produced proof folder proofs/QubesOS__qubes-gui-daemon__<n>" |
| qubes-issues 11348, 11350, 11354, 11356 | TR2a | Claude Opus 5.5 (share 1.0) | attribution.json: "produced proof folder proofs/QubesOS__qubes-issues__<n>" |
| qubes-issues 11371-11372, 11373, 11374, 11375-11376 | TR-issues | Claude Opus 5.5 (share 1.0) | attribution.json: "produced proof folder ..." |
| qubes-issues 10621, 10936 | IF2 | Claude Opus 5.5 (share 1.0) | attribution.json and IF2/SUMMARY.md line 55 |
| gui-daemon xfce4-screensaver-popups, qubes-issues 11050-xss-lock-sleep | IF9 | Claude Opus 5.5 | IF9/SUMMARY.md line 35; attribution.json for qubes-gui-daemon#201 |
| qubes-issues 11352, first record (patched RPM) | B2B | Claude Opus 5.5 (share 1.0) | attribution.json session counts for lane B2B |
| qubes-issues 11352, second record (installed file) | L1b-firewall-gui-builder | not recorded | no session record, no statement in its SUMMARY.md |
| gui-daemon mapnotify-map-info | L1b-firewall-gui-builder | not recorded | same |
| gui-daemon trayicon-bounded-pixmap, window-dump-grant-cap | EXP-U10-ver | not recorded | no session record, no statement in its SUMMARY.md |
| gui-daemon trayicon-bounded-pixmap-xfce | UNBLOCK-TRAY | not recorded | no session record, no statement in its SUMMARY.md |
| qubes-issues 11369-xen-mitigations | EXP-11369-SIDECHAN | Gemini 4 Neon (share 1.0, 167 messages) | attribution.json session counts for that lane; the judge JQ-11369 ran 81.6% Gemini 4 Neon, 18.4% Claude Opus 5.5 |

2026-12-14T22:08:29Z: the retry engine moved this session from anthropic/claude-fable-5-2 to ai-gateway-anthropic/claude-fable-5-2 (same model, Claude Fable 5.2, another route). Pages written from here on (11354 onward, and edits to earlier pages) are by Claude Fable 5.2 through that route.

2026-12-15T09:52:21Z: this resumed session runs on anthropic/claude-fable-5-1 (Claude Fable 5.1; PI_MODEL=claude-fable-5-1, writer gate note family.note: fable-5-2 -> fable-5-1). Pages 11354, 11356, 11369, 11371-11372, 11373, 11374, 11375-11376 and every edit from here on are by Claude Fable 5.1.

2026-12-15T10:09:02Z: third run on anthropic/claude-opus-5-5 (writer gate fable-5-2 -> opus-5-5). 2026-12-15T10:20:24Z: moved to ai-gateway-anthropic/claude-opus-5-5 (same model, Claude Opus 5.5). Edits from 10:09 onward (the 11352 unit-test lines, the 11356 revision, pages 11354, 11369, 11371-11372, 11373, 11374, 11375-11376) are by Claude Opus 5.5.

2026-12-15T13:23:52Z: sixth run, long-lived session, on anthropic/claude-opus-5-5 (writer gate fable-5-2 -> opus-5-5). Its transcript has 101 assistant messages up to 14:37 UTC, all from anthropic/claude-opus-5-5, with no refusal fallback. The round-3 revisions of all pages are by Claude Opus 5.5.
