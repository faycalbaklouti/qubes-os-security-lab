# Council RESUBMIT-V3-desktop-linux-common-2-PR-84-body, round 2 (prose, QubesOS/qubes-desktop-linux-common), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-common-2-PR-84-body/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A `menu-items` entry containing "/" can lead `qvm-appmenus --update` outside the qube's icons directory." WITH "A "/" in `menu-items` can take `qvm-appmenus --update` outside the qube's icons directory."
- REPLACE "`appmenus_create()` already ignores such entries because it matches .desktop files by base name." WITH "`appmenus_create()` already skips them by matching .desktop files by base name."
- REPLACE "The repository's CI job passes on each commit (22, 22 and 23 tests, pylint 10.00/10), and the new test fails on main." WITH "CI passes on main and both commits (22, 22 and 23 tests; pylint 10.00/10). The new test fails on main."
- REPLACE "On main the blue qube's icon turned red, and with this branch it stayed blue." WITH "The blue qube's icon turned red on main and stayed blue on this branch."
- REPLACE "A normal `menu-items` list and an empty one gave the same icons and menu entries in every build." WITH "Normal and empty `menu-items` lists gave identical icons and menu entries across builds."

### Reader

1. Updating one qube's application menu can overwrite another qube's icons. The fix makes icon creation follow the same filename restriction as menu creation.

2. Users can see another qube's Firefox icon tinted with the wrong label colour if dom0 or a management qube sets a `menu-items` entry containing a path outside the qube's icons directory.

3. `appicons_create()` skips entries containing `/`.

4. `appmenus_create()` already matches desktop files by base name, so there's no reason to accept paths when creating their icons.

5. I'd check that the regression test leaves the other qube's icon untouched and that valid entries in the same list still get correctly tinted icons.

6. “Written with AI assistance: an AI agent found the bug, wrote the patch, the test and this text, and ran all tests, with no manual check.”

7. Yes. I'd want to see the before and after results on a live Qubes system, especially whether normal icon updates still work.
