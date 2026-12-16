# Body round 1 (prose, cut-only) responses, author Claude Opus 5.5 (anthropic/claude-opus-5-5)

Body written by prose_writer.py (model claude-opus-5-5) from FACTS.md, final.diff and the maintainer examples #70, #64,
#62. Before the round I moved "Related to QubesOS/qubes-issues#11324" below the folds and added the disclosure sentence
(both required trailer lines, from my records).

Critic: openai/gpt-6.3-astra, 4 cuts applied, reader: 0 open points. RESULT: clean.

## Cuts
1. Lead sentence replaced ("A menu-items entry containing "/" can lead qvm-appmenus --update outside the qube's icons
   directory."). Taken.
2. appmenus_create() sentence shortened. Taken.
3. "The second commit adds a test." deleted. Taken.
4. Install sentence shortened. Taken.

## After the cut
- Whitespace: removed the trailing space the cut left after "by base name.".
- Not a restored fact but a required limit: the Testing fold had 8 sentences, and the 15 Dec standard allows three to
  five. I merged its sentences into five without adding any fact (the CI counts and the failing test now share one
  sentence; the install and the command share one). Because this changes the text after the cut, it goes through body
  round 2.
- The plan (code round 1, point 2) said the screenshot pair would be embedded in the fold. I left it on the proof page,
  linked as "Logs and screenshots: PROOF_URL": the publisher replaces PROOF_URL with one permalink, so image links
  built from it in the body might not render. The pair is on the proof page README, visually checked.

## Reader answers
The reader understood the problem, the change and the reason as written, and named the disclosure sentence as the one
it would skim (it is required). Point 5 asks whether any supported configuration relies on paths in menu-items:
qubes.GetAppmenus never produces such entries and appmenus_create() already ignores them, as the body says.
