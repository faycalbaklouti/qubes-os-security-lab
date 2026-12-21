skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council (+bun test reference) 2026-12-21T01:08:40Z
guide read: none exists for this file (our own omo extension, tracked in faycalbaklouti/qubes-os-security-lab ops/omo/); followed the file's own idioms 2026-12-21T01:10Z

Owner note (C1.2)
1. Owner: the episode's rung list. handleDecline (fresh episode) and fireRetry (chain retry) build it; advance() walks it and is the one re-run path (setSessionModel, level, saveState, notify, sendUserMessage).
2. Existing helpers reused: sameModel, the chain filter, advance(), resendContent(), numbers() for the env override.
3. Siblings: the chain already leaves the primary out in both builders; finish()/restore() key the stay and the switch-back on episode.rung.
4. Places this patch changes: loadConfig (key + env), one rungsFor() used by both builders (replaces the two chain filters), advance() (same-model re-run leaves episode.rung unset; notify wording), resendContent() (note wording for a same-model re-run), the loaded entry, VERSION, header comment.

Runtime facts checked in the senpi 5.1.160 binary (minified source, grep):
- PolicyRefusalStreak.refused(): a 2nd refusal by the same model with a different last user input -> blocked -> addHold("blocked_by_history").
- sendUserMessage(..., inputOrigin="extension"): while _engineTurnHold.held, extension input becomes a held custom message (does not run).
- pi.setSessionModel -> session.setSessionModel -> _setModel -> _switchActiveModel -> _clearBlockedByHistory() unconditionally (no same-model shortcut; only auth/deferral exits).
=> a same-model re-run must still call setSessionModel(primary), or its 2nd re-send would wait for a person.

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-21T02:17:35Z (resume for the owner decision: install on aws2 and doc updates, no code edits)

skills loaded: clear-human-communication qubes-description-quality 2026-12-21T03:00:22Z (third run: install re-check, note edits, copy to the lab host, STATUS; no code edits)
