# RESUBMIT-ISSUES-qi-6-11390, round 1 (plan): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Round 1 was incomplete: GPT 6.3 Astra failed (code 0), so only Gemini 4 Neon and Gemini 4 Carbon (one family) answered. Round 2 runs on the text, with PLAN.md and these responses as context.

## ai-gateway/gemini/gemini-4-neon

- B1, trace hides redirections and the script's own exit code; steps unlisted; no starting state: accepted. The reproducer was rerun on 15 Dec 14:47 UTC with `set -v` (commands print as written, redirections included), `mktemp -d` instead of `/tmp/t`, and `; echo "exit $?"` right after `update-rpmbuildinfo`. The steps are now four numbered steps that start "In a qubes-builderv2 checkout of main", with the same commands as the run (repro-steps.sh, repro-run.log).
- B2, "every file a build's buildinfo lists" overstates (missing files are dropped) and has a possessive: accepted. Sentence 1 is now "hashes and signs the files that a buildinfo lists, also when a listed path points outside the build directory"; no possessive.
- B3, hardening reason doesn't address the host-file exposure, build-container context missing: accepted. Brief summary now says the buildinfo comes from the build executor while signing runs on the signing host, that only the SHA-256 and size of existing files get signed (not their contents), and then the RPM-signing reason.
- B4, release line, container-only limitation, trailer placement: accepted. Release line "R4.3 (qubes-builderv2 main 12fc331)" (no code spans); "I ran the steps in the qubesos-ci container image, not on a Qubes OS system."; the trailer is the last two lines, after the fold.
- NB Expected modality, possessive, source link: partly accepted. Expected keeps the present tense used by the project's own Expected sections ("`titled.trusted.pdf` is created", #11298 style) and now links the header comment at 12fc331#L5 and quotes it; "Its header comment" has no possessive on a program name.
- NB the PR's proof link (1f68637): accepted. The issue no longer links the PR's proof; the PR carries it ("Proposed fix, with before and after runs of `./qb package sign`").
- NB numbered steps, mktemp, full hash: accepted (see B1); Actual shows the full 64-character hash.
- NB #11042 citation and the kept-title WARN: accepted; the title WARN is answered in NOTES.md (title kept by the lane constraint).

## ai-gateway/gemini/gemini-4-carbon

- B1, overclaim, unbackticked slug, possessive: accepted. "Qubes Builder v2" in plain words; see Neon B2. (The cited `-e` check at line 66 doesn't exist in 12fc331, the loop is lines 47-51; the overclaim is still real because a missing file makes `stat` fail and the loop stop, which is the PR's Case B.)
- B2, unnumbered steps relative to a checkout, trace without redirections: accepted, see Neon B1.
- B3, contradictory security framing, "container" too narrow: accepted. "build executor" instead of "build container"; the summary states what leaks (hash and size, not contents) and why it is hardening, in complete sentences.
- B4, `<summary>` and trailer order: accepted; the fold has a summary, the trailer follows it.
- NB release line: accepted (see Neon B4).
- NB negative "signs nothing": accepted; Expected is now "rejects the `../outside.txt` entry and exits with an error".
- NB D1a vs FACTS 7: accepted; one permalink to the loop (lines 47-51), the PR link, the container note, the fold.
- NB kept title: accepted, answered in NOTES.md.

Decision: D1a, D2a as corrected, D4a with the rerun. Diff of the text: body.md replaces current-body.md entirely.
