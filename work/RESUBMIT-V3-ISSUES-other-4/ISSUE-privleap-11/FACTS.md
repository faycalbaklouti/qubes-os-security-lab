# FACTS for Kicksecure/privleap#11 (minimal edit of our own issue body)

Title (unchanged): PrivleapCommon.parse_config_file does not reset current_stream_stdin between [action:] sections [bug:low]

The maintainer (ArrayBolt3) answered by quoting the body's first sentence in two parts. It MUST stay exactly as below, byte for byte, as the first paragraph's first sentence:

In `PrivleapCommon.parse_config_file` (`f78dcfdd`), `current_stream_stdin` is not reset when starting a new `[action:...]` section (and duplicate `StreamStdin` keys are accepted).

- Second sentence (replaces the old one): The next action in the same file then inherits `StreamStdin=true` even if it omits that key.
- One sentence before the fold: where it was seen: privleap 3:7.2-1 built from f78dcfdd, on a Whonix-Workstation 18 qube.
- Fold (plain, summary like "Seen on 3:7.2-1 built from f78dcfdd"), two cases, verbatim:
```
# Case A: /etc/privleap/conf.d/l5-stdin.conf
[action:l5-first]
Command=/usr/bin/true
AuthorizedUsers=user
StreamStdin=true

[action:l5-second]
Command=/usr/bin/cat
AuthorizedUsers=user

$ printf 'L5-STDIN-BLEED-MARKER\n' | leaprun l5-second
leaprun l5-second rc=0 output=[L5-STDIN-BLEED-MARKER]

# Case B: /etc/privleap/conf.d/l5-dup.conf
[action:l5-dup]
Command=/usr/bin/cat
AuthorizedUsers=user
StreamStdin=false
StreamStdin=true

$ printf 'L5-DUP-STDIN-MARKER\n' | leaprun l5-dup
leaprun l5-dup rc=0 output=[L5-DUP-STDIN-MARKER]
```
- Below the fold: Full log: PROOF_URL
- Nothing else: no status of the maintainer's branch, no mention of our closed PR #12, no patch link, no headings. The text is three short parts: the two sentences, one "seen on" sentence with the fold, the proof line; then the disclosure.
- Disclosure facts: AI models found the bug, ran the test on the built package and wrote this text; nobody re-ran the steps by hand.

Format rules for this text:
- Kicksecure has no issue template: plain paragraphs, no headings. Steps as a short numbered list or one code block. Expected and Actual one line each.
- Exactly one plain <details><summary>...</summary> fold (non-bold summary) with the decisive lines below; no "Testing and verification" spoiler (that is for PRs).
- The proof link is written literally as PROOF_URL (the publisher replaces it). Use it once, e.g. "Full logs: PROOF_URL".
- No security claim of any kind (this is a bug, tagged [bug:low]).
- Last line, exactly one sentence: Written with AI assistance: <what the AI did and what was checked by hand>.
- Name the issue's pull request as "#N" (same repository).
