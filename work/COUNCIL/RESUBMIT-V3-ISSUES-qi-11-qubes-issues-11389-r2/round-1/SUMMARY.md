# Council RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389-r2, round 1 (issue, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389-r2/round-1/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An ordinary password hash renders fine." WITH "An ordinary password hash renders."
- REPLACE "Step 3 binds a test file over `/etc/shadow` in a private mount namespace, so Salt never reads the real file and no account changes." WITH "Step 3 mounts a test file over `/etc/shadow` in a private mount namespace. Salt never reads the real file or changes accounts."
- REPLACE "The pillar fails to render with `SaltRenderError: did not find expected tag URI`." WITH "Salt reports `SaltRenderError: did not find expected tag URI`."
- REPLACE "On bare-metal 4.3.2 dom0, `!$6$...` and `*` also fail to render." WITH "On bare-metal dom0, `!$6$...` and `*` also fail to render."

### Reader

1. Salt fails to render the `sys-gui-vnc` pillar when the first member of the `qubes` group has a locked password. YAML interprets the unquoted password field as syntax rather than a string.

2. On Qubes OS 4.3.2, users with that account configuration and the pillar enabled get a `SaltRenderError`. Ordinary password hashes work. The report identifies the same code in `sys-gui-gpu` but doesn't say whether that pillar was tested.

3. The linked PR quotes the password hash.

4. Quoting tells YAML to treat values such as `!!` as literal strings, preserving the original password field.

5. I'd check that the fix covers both pillars and preserves `!!`, `!$6$...`, `*` and an ordinary password hash exactly. I'd also ask whether the failure blocks unrelated Salt operations while the pillar is enabled.

6. “Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Output of step 3” to confirm the reported error, then check the linked PR for the results after the fix.
