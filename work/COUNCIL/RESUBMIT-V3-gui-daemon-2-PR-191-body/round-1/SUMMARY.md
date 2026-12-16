# Council RESUBMIT-V3-gui-daemon-2-PR-191-body, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 49 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 40 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-2-PR-191-body/round-1/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If the list is long, for example 1000 values, qubes-guid aborts in `malloc()` before it shows any window of that qube." WITH "With a long list, qubes-guid aborts in `malloc()` before showing any of the qube's windows."
- REPLACE "`parse_cmdline_prop()` stores the values as `long`, which is what Xlib expects for format-32 properties. It only allocates 4 bytes per value, though." WITH "`parse_cmdline_prop()` allocates 4 bytes per value but stores a `long`, as Xlib expects for format-32 properties."
- REPLACE "This change allocates `sizeof(*value_c)` per value, the same way the atom branch next to it uses `sizeof(Atom)`." WITH "Allocate `sizeof(*value_c)` per value, as the adjacent atom branch does with `sizeof(Atom)`."
- REPLACE "An empty item (`c:1,,2`) still ends qubes-guid through the existing `assert()`. This PR is therefore related to the issue but doesn't fix it." WITH "An empty item (`c:1,,2`) still aborts qubes-guid via `assert()`, so this PR doesn't fix the linked issue."
- REPLACE "For each build I started qubes-guid by hand with the arguments `qvm-start-daemon` uses, plus `-f` and `-p`." WITH "For each build I ran qubes-guid directly with the `qvm-start-daemon` arguments plus `-f` and `-p`."

### Reader

1. This fixes a buffer overrun when qubes-guid parses a list of CARDINAL window property values on 64-bit systems. It also explains why the separate crash reported in #11330 remains unfixed.

2. Users who start qubes-guid with a long list of CARDINAL values through `-p` can lose access to all of that qube's windows because the daemon aborts before displaying them.

3. It allocates `sizeof(*value_c)` bytes per value instead of 4.

4. Xlib expects a `long` for each format-32 value, which takes 8 bytes on 64-bit systems. Sizing the allocation from the destination type also follows the adjacent atom branch's approach.

5. I'd check that the allocation covers every value the parser writes, that a long list reaches the window intact, and that ordinary short lists still work. I'd also confirm that #11330 stays open.

6. “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.”

7. Yes. I'd want to see whether the test verified the actual property values on a displayed window, rather than just confirming that qubes-guid stopped crashing.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-2-PR-191-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a small allocation fix in `xside` for cardinal values supplied through `-p`. Each value should occupy the size of a C `long`.

2. Not stated.

3. Allocates `sizeof(long)` bytes per cardinal value.

4. Not stated.

5. I’d check what size the current code allocates, what Xlib expects for 32-bit properties on 64-bit systems, and whether multiple cardinal values are handled correctly.

6. None. Only the title was visible.

7. Yes. I’d want to see what fails before the fix and whether the resulting property contains the expected values. No testing section was visible.
