# Council RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 34 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 25 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Salt in dom0 can't render the sys-gui-vnc pillar when the dom0 user's password is locked. It happens with that pillar top enabled, when the first member of the `qubes` group has a locked field such as `!!`." WITH "With the sys-gui-vnc pillar top enabled, Salt in dom0 can't render the pillar if the first member of the `qubes` group has a locked password field such as `!!`."
- REPLACE "Run these as root in dom0." WITH "Run as root in dom0."
- REPLACE "Enable the pillar top. If it is already enabled (listed in `/srv/pillar/_tops/base/`), skip this and the cleanup in step 4." WITH "Enable the pillar top. If already listed in `/srv/pillar/_tops/base/`, skip this step and `top.disable` in step 4."
- REPLACE "Write a test file with a locked password for the first member of the `qubes` group:" WITH "Write a test file with `!!` for that user:"
- REPLACE "The pillar puts the hash into YAML without quotes. YAML then reads the unquoted `!!` as a tag:" WITH "The pillar leaves the hash unquoted, so YAML reads `!!` as a tag:"
- REPLACE "On a bare-metal 4.3.2 dom0, a `!$6$...` or `*` field fails to render in the same way." WITH "On bare-metal 4.3.2 dom0, `!$6$...` and `*` also fail to render."
- REPLACE "It also changes what an empty field gives, and the PR explains why." WITH "It also changes the result for an empty field and explains why."

### Reader

1. Salt fails to render the `sys-gui-vnc` pillar when the first member of the `qubes` group has a locked password. The template inserts the password field into YAML without quoting it, so YAML interprets `!!` as a tag.

2. Qubes OS 4.3.2 users with the `sys-gui-vnc` pillar enabled and a locked password field for that group member get a `SaltRenderError`. The `sys-gui-gpu` template contains the same code, but the report doesn't say whether it was tested.

3. PR #101 quotes the password hash and changes how an empty password field is handled. The new result for an empty field is not stated.

4. Quoting makes YAML treat the password field as a literal string. The reason for changing empty fields is not stated here.

5. I'd check how the fix handles empty fields, whether ordinary hashes are preserved exactly, and whether both GUI pillars were tested. I'd also want the missing proof link.

6. I skimmed these sentences:
   - “If already listed in `/srv/pillar/_tops/base/`, skip this step and `top.disable` in step 4.”
   - “Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.”

7. There is no “Testing and verification” section here. I'd open “Output of step 3” to confirm the reported error and look at the linked PR for the results after the fix.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "fails to render" WITH "can't render"

### Reader

1. `qubesctl` fails to render the Salt pillar for `sys-gui`. The failure occurs when the dom0 user's password is locked.

2. Users with a locked dom0 password can't render the `sys-gui` pillar with `qubesctl`.

3. Not stated.

4. Not stated.

5. Why does pillar rendering depend on the password state? Does the proposed fix work with both locked and unlocked passwords?

6. None. I read the whole title.

7. Yes, if available. I'd want to see the failure reproduced with a locked password and successful rendering in both cases after the fix.
