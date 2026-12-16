# Council RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389/round-3/cut-body.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Salt in dom0 can't render the sys-gui-vnc pillar when the dom0 user's password is locked. This happens with that pillar top enabled, when the first member of the `qubes` group has a field such as `!!`." WITH "Salt in dom0 can't render the enabled sys-gui-vnc pillar if the first member of the `qubes` group has a locked password field such as `!!`."
- REPLACE "`pillar.get` prints `!!`, the field from the test file." WITH "`pillar.get` prints `!!`."
- REPLACE "It also gives `!` instead of the hash of `123456` for an empty field, and explains why." WITH "It also changes the result for an empty field and explains why."

### Reader

1. Salt can’t render the `sys-gui-vnc` pillar when the first member of the dom0 `qubes` group has a locked password field. The pillar inserts the field into YAML without quotes, so YAML interprets `!!` as a tag. The `sys-gui-gpu` pillar contains the same code.

2. On Qubes OS 4.3.2, users with the affected account configuration who enable the `sys-gui-vnc` pillar get a `SaltRenderError` instead of the password field. Ordinary password hashes work.

3. The linked PR quotes the password hash. It also changes how an empty password field is handled, but the new behavior isn’t stated here.

4. Quoting keeps YAML from interpreting the password field as syntax. The reason for changing the empty-field behavior is left to the linked PR.

5. I’d check that both pillars preserve locked and ordinary password fields exactly, and ask what an empty field becomes and whether that changes login behavior. I’d also want the actual proof link in place of `PROOF_URL`.

6. “The `sys-gui-gpu` pillar has the same lines.”

   “Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.”

7. There’s no “Testing and verification” section here. I’d open “Output of step 3” to confirm the failure, then look for the before-and-after results in the linked PR, particularly for the empty field.
