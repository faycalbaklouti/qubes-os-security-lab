# Round 5 (arbiter round) answers, part B (pages 12 to 23), DOCS-ADV-02-1, written 15 Dec 2026 by Claude Opus 5.5

Round 5 was the arbiter round that the council rule allows after four rounds; its rulings are followed below. Keys: G = GPT 6.3 Astra, N = Gemini 4 Neon; Gemini 4 Carbon timed out. B = blocking, NB = non-blocking.

## Blocking points

- G-B1 and N-B1 (14, the lead says both components still accept the requests): fixed. "The audit found a few requests that Split-GPG2 and a small signing helper in the vault qube handled wrongly. The effects were ... The signing helper still allows that on 15 December 2026, and the Split-GPG2 items were not re-checked."
- G-B2 (18, the trace comment says sync frames carry 0 leaked bytes, while the trace shows 12/65): fixed outside the trace, which stays as recorded: "In this trace the first sync frame had no non-zero bytes after its name, and the empty frame that ends the sync had 12 of 65. The trace doesn't show what those 12 bytes are." The runtime-write paragraph (29 of 48) follows.
- G-B3 (23, hardware named as a precondition of the copy): fixed in the lead ("If an administrator switches a running qube back to dom0 for audio, dom0 copies the forged microphone state into its own QubesDB. A recording would also need microphone hardware attached to dom0, and the unit test showed only the copied state.") and in the section ("The copy needs ... A recording would also need ...").

## Non-blocking points, following the arbiter's rulings

- 12 (G, N): "The commit makes the restore report the error. It doesn't change what gets written."; the virtual-machine paragraph now names the installed 4.3.36 client and upstream `main` as the exit-0 arms (proof table). The 12 December date is in the proof's run log (`live-truncated-restore.log`, timestamps 2026-12-12T16:53). The S6 sentence about `#545` is split. The past tense of "accepted prefixes" stays as in the base page (not re-checked).
- 13 (G): "That is the control Qubes OS enforces." The rating line and the title stay, as the arbiter ruled.
- 14 (G): kept "With the patch of this repository, which was not sent" (avoids a possessive on the repository).
- 15 (G, N): the heading is "When the Whonix gateway firewall can fail open", with the old anchor kept inline; "The gateway is open only if ..."; "Its traffic can then bypass Tor"; "Qubes OS does not stop you"; the Shown-by row adds that the current 4 commits pass `pytest` on `main` and `release4.3` (Verified successors: 10/10 and 9/9).
- 16 (N): the S6 sentence is split, and qubes-issues#11331 is linked; "which Qubes OS treats as equal to dom0".
- 18 (G, N): "forwards all 72 bytes over Xen vchan to the untrusted qube, setting only the last byte of the name field to zero" (the 4.3.3 `verify_hdr()` forces `path[63]`); "When this was checked, the head of the 4.3 branch was `v4.3.4`"; the `56/57 / 112` counts stay as the two harnesses reported them (the build log gives "112 nonzero header-tail bytes"); visible sentences split to two identifiers.
- 20 (N, G): both S6 sentences split; qubes-issues#11017 linked; ampersands spelled out; visible sentences split to two identifiers. Kept: "The dom0 confirmation prompt never shows that intended target." This is a base statement; the live record says the prompt choice "does not decide" and does not cover what the prompt shows, so it is listed as unverified in the summary instead of being changed.
- 21 (G, N): "A full chain from a management qube calling `admin.vm.feature.Set` ..." (the `#84` proof's own limit); ampersands; "Qubes OS"; visible sentences split.
- 22 (G, N): "The review found no way for the stale value to harm Xen or another domain."; "Qubes OS" for the system; visible sentences split. Kept: the list of configuration values found on the live dom0.
- 23 (N, G): "Upstream reworked the border drawing in `xside.c` on 5 December" (the `border-bypass` merge `4d8c251` and its three `xside:` commits, lab-host clone); the title says "tray icons can carry 4 bytes of dom0 stack"; visible sentences split. Rejected: a relative link for `[proofmap]`. The brief keeps link targets and permalinks exactly, and GPT asked to keep the permalink.
- Placeholders in commands (N): rejected; commands stay verbatim.
- `VM` and `DispVM` in folds (N): kept where they name a class or sit in a technical fold about Xen domains.

## Checks after the revision

All 22 pages: fact check OK (page 18 keeps its corrected anchor), no old anchor lost, render check 0 errors, style check 0 FAIL.
