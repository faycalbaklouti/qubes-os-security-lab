# Council RESUBMIT-V3-desktop-linux-common-2-PR-84-body, round 3 (prose, QubesOS/qubes-desktop-linux-common), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 28 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-common-2-PR-84-body/round-3/cut-body.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "entries that contain" WITH "entries with"
- REPLACE "`appmenus_create()` already skips them by matching .desktop files by base name." WITH "`appmenus_create()` already matches .desktop files by base name."
- REPLACE "The blue qube's icon turned red on main and stayed blue on this branch." WITH "That icon turned red on main and stayed blue on this branch."

### Reader

1. `qvm-appmenus --update` can overwrite another qube's application icons if `menu-items` contains a relative path. The patch rejects entries containing `/` to keep icon updates within the intended qube.

2. A misconfigured `menu-items` feature in dom0 or a management qube can leave users seeing another qube's Firefox icon tinted with the wrong label colour. An ordinary qube cannot set the feature itself.

3. `appicons_create()` skips entries containing `/`.

4. `appmenus_create()` already matches desktop files by base name, so icon creation can follow the same restriction without losing legitimate menu entries.

5. I'd check that a rejected entry leaves the other qube's icon untouched, that valid entries in the same list still work, and that no supported use of `menu-items` requires paths.

6. “Written with AI assistance: an AI agent found the bug, wrote the patch, the test and this text, and ran the tests in the CI container and on a Qubes OS 4.3.2 machine, with no manual check.”

7. Yes. I'd want to see how the test established that the other qube's icon stayed unchanged and that normal icon updates still worked.
