# FINDINGS-EXP-U52-A2 lane notes

Moved lane: continues FINDINGS-EXP-U52 (stranded on lanes4). FINDINGS-EXP-U52 left only STATUS (moved); no PLAN, NOTES, SUMMARY, council logs or queue items of its own.

2026-12-16T09:44:03Z skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council
2026-12-16T09:44:03Z queue check: JUDGE-QUEUE items/held for this audit are only EXP-U52-ver-qubes-air-sshproxy-bypass and EXP-U52-ver-qubes-salt-config-grpcproxy-bypass (texts now by COMMUNITY-SEC-DRAFT); nothing queued by FINDINGS-EXP-U52.
2026-12-16T09:44:03Z session model: configured anthropic/claude-fable-5-1; the retry engine moved the session to anthropic/claude-opus-5-5 before the first reply (see SUMMARY.md model record).
2026-12-16T10:05:47Z facts checked against raw logs (EXP-U52 finding-02..05 poc logs, EXP-U52-ver logs, XFAM VERDICTS.md, COMMUNITY-SEC-DRAFT proof folder traces). Corrections to the finder recorded in the notes page section "Claims that were corrected".
2026-12-16T10:05:47Z fresh checks today: rfswift.io/docs/guide/qubes-os/ (template network + curl|sh from main; "will not persist" sentence; privileged mode advice), yum.qubes-os.org/r4.3/templates-community/rpm/ (14 files, Kicksecure 18 and Whonix 18, no Kali), git ls-remote heads (qubes-salt-config now 69a20636, cited files unchanged since 08470ce; others unchanged), anonymous GitHub issue lists of slchris/qubes-air and slchris/qubes-salt-config (no report of this finding).
2026-12-16T10:05:47Z model check: session transcript has 50 Opus 5.5 assistant messages and 3 Fable 5.1 messages, all three 'error 400 Operation not allowed' with no content. Writer = anthropic/claude-opus-5-5.
