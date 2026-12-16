# Council RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101, round 4 (prose, QubesOS/qubes-mgmt-salt-dom0-virtual-machines), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r4.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 36 s |
| reader body-r4.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 24 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r4.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101/round-4/cut-body-r4.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The sys-gui-vnc and sys-gui-gpu pillars copy the password field of the first user in the qubes group from /etc/shadow into YAML without quotes." WITH "The sys-gui-vnc and sys-gui-gpu pillars copy the first qubes group member's /etc/shadow password field into YAML unquoted."
- REPLACE "Single-quote the value in both files. Neither crypt hashes nor lock markers contain single quotes." WITH "Use single quotes in both files because neither crypt hashes nor lock markers contain them."
- REPLACE "I tested in dom0 of a bare-metal Qubes OS 4.3.2 install with Salt 3007.15. I compared the signed stock 4.3.19 package with builds of the base commit and this branch." WITH "In dom0 on bare-metal Qubes OS 4.3.2 with Salt 3007.15, I compared signed stock 4.3.19 with builds of the base commit and this branch."
- REPLACE "For each one I bound a test file over /etc/shadow in a private mount namespace and tried five password fields: a normal `$6$` hash, `!!`, `!$6$...`, `*` and an empty field." WITH "For each build I bound a test file over /etc/shadow in a private mount namespace and tried five password fields."
- REPLACE "a normal hash and an empty field rendered the same as on stock." WITH "a normal `$6$` hash and an empty field matched stock."

### Reader

1. The sys-gui-vnc and sys-gui-gpu pillars can break Salt in dom0 when the first member of the qubes group has a locked password. Quoting the password field prevents YAML from interpreting it as syntax.

2. Users with either pillar enabled and a password field such as `!!`, `!$6$...` or `*` can't apply even unrelated Salt states in dom0.

3. It wraps the password field in single quotes in both pillars.

4. Neither crypt hashes nor password lock markers contain single quotes, so the field can be quoted directly.

5. I'd check that both pillars render with `!!`, `*`, a locked hash and an ordinary hash, that the resulting strings match the original fields exactly, and that an unrelated Salt state applies again.

6. “Written with AI assistance: AI models found the bug, wrote the patch and this text, and tested the packages in dom0 of a Qubes OS 4.3.2 test install, with nothing checked by hand.”

7. Yes. Both trace summaries mention only `!!`. I'd open the testing section to see which other password values and pillars were tested and whether an unrelated state applied successfully.
