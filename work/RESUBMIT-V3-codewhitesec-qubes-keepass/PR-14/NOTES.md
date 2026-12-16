# Lane notes: RESUBMIT-V3-codewhitesec-qubes-keepass

skills loaded: qubes-code-quality qubes-submission-council qubes-description-quality clear-human-communication 2026-12-16T05:55Z
guide read: qubes-keepass 2026-12-16T05:56Z - no guide exists (not in qubes-code-quality/references/repos/, not in STYLE-*/repos/ on the lab host). Used the repository itself instead: 8 files, no tests, no CI, no .github; maintainer Tobias Neitzel (qtc-de) writes plain bash with parameter expansion (get_xprop) and imperative capitalised commit subjects with short prose bodies; merge commits by David Elze.

Writer model: Claude Opus 5.5 (anthropic/claude-opus-5-5; Fable unavailable at lane start, per family.note).

## PR #14 state (read 2026-12-16T05:56Z)
- head d87d050357629761b77222aaae93372883ad894d on xfce-focused-window, base main = cd22a3850988 (upstream main unchanged since).
- One commit, qubes-keepass-dom0.sh +3/-1, tree b6f631db44fa219bae7886f1387b2f9e5ae2d1f7.
- No reviews, no comments, no labels. Fixes #10 (n1ete, 2024-01-26; qtc-de asked how to debug, 2024-03-16).
- Duplicate check: the repo's PR list (state=all) has no other PR for #10; #11 (Mystic-Ivy, TOTP) is unrelated. submissions.md lists only our #14. No JUDGE-QUEUE items/held/done for keepass.

## Attribution (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB)
- finding: none (problem reported by a person, n1ete in #10)
- verification: Claude Fable 5.2, Gemini 4 Carbon (advisory 56 review field)
- patch: unknown (commit first appears in session K1a-sub output, no edits found) -> code is written again in this lane
- review: unknown
- text (old body): Claude Opus 5.5 (K1a-sub)

## Owner note (C1.2)
1. Owner: get_id() in qubes-keepass-dom0.sh, which turns the root window's _NET_ACTIVE_WINDOW into one window id.
2. Existing helper: none for this; get_xprop() parses other xprop output with bash parameter expansion (`${VALUE#*\"}`, `${VALUE%\"*}`), the idiom the fix copies.
3. Siblings: get_xprop() reads per-window properties from `xprop -id`; unaffected (single-value properties).
4. Places this patch will change: get_id() only.

Duplication counts (C3.7): `xprop -root _NET_ACTIVE_WINDOW` 1 place on base, 1 on head; window-id parsing 1 place on base, 1 on head.
