# Responses to council round 8: EXP-U43-ver-qubes-mcp-menu-items-issue

Answered by Claude Fable 5.2 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points). openai/gpt-6.3-astra and anthropic/claude-opus-5-5: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-neon: ready. The round-8 text is kept as `issue-round-8.md`.

Three points concern the sentences I added after round 7, and each comes with a replacement. I took those three as given and declined the rest. Round 9 confirms them.

## openai/gpt-6.3-astra

1. W1/W9, "the GUI domain of the qube". Fixed with your wording, in the issue and on the proof page: "the interface qube, which is dom0 by default". The Qubes glossary lists "GUI domain" as the outdated term for "interface qube".
2. T7, "[README.md](README.md) says what the other four are." Fixed with your sentence on the proof page: "The [README.md](README.md) lists the other reports and explains what the build included."
3. S4/T7, "which is still open". Kept in the text; anthropic/claude-opus-5-5 found the pull request open today. POSTING.md item 7 now tells the posting judge to check it again and to hold the report if it is merged or closed.
4. Title, opening and priority. Kept.
5. Evidence and scope. Kept.
6. Disclosure and proof link. Kept; `TRACKER_SHA` is filled by the posting judge.

## ai-gateway/gemini/gemini-4-neon

1. W7, "There it runs as the dom0 user" can read as true of any interface qube. Fixed with the wording of anthropic/claude-opus-5-5: "In dom0 it runs as the dom0 user".
2. T2, the place of "The proof page has its full rule." Declined: "its" follows a sentence whose subject is the prototype, and the sentence is correct where it stands.

## anthropic/claude-opus-5-5

1. "There it runs as the dom0 user". Fixed with your sentence: "In dom0 it runs as the dom0 user ([`qubes.UpdateAppMenusFor`](…)), so it can recolour only PNGs that the dom0 user can write."
2. Facts checked against the sources. No change.
3. The `[sec:low]` tag here and the `[bug:low]` tag on the Qubes pull request. No change; the two projects have different threat models, as you say.
4. The hub call is described twice. Declined again, for the round-7 reason.
5. Remaining decisions. Kept.

Choice (validate both menu features, keep the question): kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
