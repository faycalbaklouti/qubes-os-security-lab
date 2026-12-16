# Council RESUBMIT-V3-desktop-linux-common-2-PR-84-body, round 1 (prose, QubesOS/qubes-desktop-linux-common), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 24 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-common-2-PR-84-body/round-1/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When a qube's `menu-items` feature holds an entry with a "/", `qvm-appmenus --update` follows that path out of the qube's icons directory." WITH "A `menu-items` entry containing "/" can lead `qvm-appmenus --update` outside the qube's icons directory."
- REPLACE "`appmenus_create()` already matches .desktop files by base name, so such an entry never got a menu entry, and icons and menu entries now agree." WITH "`appmenus_create()` already ignores such entries because it matches .desktop files by base name."
- DELETE "The second commit adds a test."
- REPLACE "On a Qubes OS 4.3.2 machine I installed dom0 packages built from main, then from this branch, then from main again." WITH "On Qubes OS 4.3.2 I installed dom0 packages from main, this branch and main again, in that order."

### Reader

1. `qvm-appmenus --update` can overwrite another qube’s application icon when a `menu-items` entry contains a path. The patch makes icon creation follow the same filename restriction as menu creation.

2. A user can see another qube’s Firefox icon tinted with the wrong qube’s label colour. Only dom0 or a management qube can set the offending feature.

3. `appicons_create()` skips entries containing `/`.

4. `appmenus_create()` already matches desktop files by base name, so there’s no reason for icon creation to accept paths.

5. I’d check that the offending entry leaves the other qube’s icon untouched, that valid entries in the same list still work, and that no supported configuration relies on paths in `menu-items`.

6. “Written with AI assistance: an AI agent found the bug, wrote the patch, the test and this text, and ran all tests, with no manual check.”

7. Yes. I’d want to see the before and after results for the other qube’s icon and confirm that ordinary icon updates still work.
