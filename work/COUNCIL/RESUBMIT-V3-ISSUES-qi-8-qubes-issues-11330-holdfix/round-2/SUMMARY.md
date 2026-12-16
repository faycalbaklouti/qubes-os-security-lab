# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330-holdfix, round 2 (issue, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: ai-gateway/gemini/gemini-4-neon | 2 cuts applied, 0 not found | - | - | 220 s |
| reader body.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 97 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 20 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330-holdfix/round-2/cut-body.md` (2 cuts applied, 0 not found in the text).

### Cuts

- DELETE "`-f` keeps the daemon in the foreground."
- DELETE "and three-value control"

### Reader

1. This is a bug report for `qubes-guid` on Qubes OS R4.3 covering two defects in the `-p NAME=c:...` cardinal-list option parser. Empty elements trigger an `i == nelements` assertion because `strtok()` skips them while the parser counts commas, and long cardinal lists cause a heap buffer overflow (hitting a glibc malloc assertion at 1000 values) because the parser allocates 4 bytes per element while storing 8-byte `long` values. The report notes this is not a security issue because `-p` values only come from dom0, and links `QubesOS/qubes-gui-daemon#191` as the fix.

2. Today, `qubes-guid` aborts with exit status 134 before displaying any qube window when given a `-p NAME=c:...` cardinal list with an empty element (tripping the `i == nelements` assertion) or 1000 values (tripping a glibc malloc assertion from writing 8-byte `long` values into a 4-byte-per-element buffer). This affects a dom0 user or script supplying those `-p` values; the text does not state whether any stock Qubes OS configuration or standard workflow passes `-p NAME=c:...`.

3. Not stated for the implementation itself, as this is an issue report rather than a pull request description. It only states the observable effect of `QubesOS/qubes-gui-daemon#191`: the daemon sets all 1000 values and rejects the empty element with exit status 1.

4. Not stated.

5. Since this is an issue rather than a PR, before merging `QubesOS/qubes-gui-daemon#191` I would check:
   - The actual diff in `QubesOS/qubes-gui-daemon#191` against the linked lines in `xside.c`, verifying that it allocates full `long`-sized slots (as Xlib's 32-bit property format expects on 64-bit platforms) with overflow checking on the allocation size, rather than narrowing the stored elements to 4 bytes.
   - Related parser edge cases beyond a middle empty element: empty lists, leading or trailing commas, non-numeric tokens, trailing junk after digits, out-of-range values for a 32-bit cardinal, and regressions in other `-p` property types.
   - Why the summary frames the second bug around 1000 values specifically when the 4-byte-vs-8-byte mismatch overflows the heap allocation for much smaller lists too (1000 appears to be just what reliably triggers a glibc abort rather than an actual boundary).
   - How setting all 1000 values was verified with `#191`, because the reproducer passes unused domain ID 9999 and therefore only exercises command-line parsing rather than applying X11 properties to a real qube window.
   - Whether any Qubes configuration or feature plumbing feeds non-dom0 data into `-p`, to double-check the non-security triage and set priority.
   - A small formatting flaw on the full-output line, which has a stray space before the colon and leaves the URL bare instead of formatting it like the proof link above it.

6. The report is concise, so I read almost all of it and would only skim or skip:
   - `Run as the desktop user in dom0.` (skimmed, since `qubes-guid` runs as the dom0 desktop user anyway)
   - `Full output : https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-issues__11330__stock-4.3.20/README.md` (skipped, since an external raw-output page is unnecessary once the code location and assertion failures are clear)
   - `Written with AI assistance: an AI found the bug, ran the commands and wrote this text, but no person re-ran them.` (skimmed as standard disclosure boilerplate, mostly noting that no person re-ran the commands)
   In addition, on the second reproducer command I skimmed past the repeated flags before `-p`.

7. There is no "Testing and verification" section in this text; the only collapsed block is `Stock qubes-gui-daemon 4.3.20 in dom0`. I probably would not open that collapsed block either: both bugs are straightforward enough to verify straight from the linked 24 lines of `xside.c`, so reading stock dom0 abort output adds little before inspecting `QubesOS/qubes-gui-daemon#191`.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330-holdfix/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This reports a crash in `qubes-guid` when parsing a list of cardinal values passed to `-p`. Either a long list or an empty element can trigger it.

2. `qubes-guid` aborts for callers that supply either kind of list. Which users encounter this in normal use is not stated.

3. Not stated.

4. Not stated.

5. How long must the list be? Can a normal Qubes configuration trigger the abort? What should happen with a valid long list versus a malformed one?

6. None. I read the whole title.

7. Yes, to see the reproducer and check how both cases are handled. No testing section is visible in the supplied text.
