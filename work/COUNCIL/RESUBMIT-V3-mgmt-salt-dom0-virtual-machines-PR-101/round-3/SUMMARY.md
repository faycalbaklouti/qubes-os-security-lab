# Council RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101, round 3 (prose, QubesOS/qubes-mgmt-salt-dom0-virtual-machines), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 35 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101/round-3/cut-body-r1.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "While either pillar is enabled, Salt states in dom0 then fail to apply, including ones unrelated to sys-gui." WITH "With either pillar enabled, even unrelated Salt states in dom0 fail to apply."
- REPLACE "This change single-quotes the value in both files." WITH "Single-quote the value in both files."
- DELETE "Ordinary hashes and empty fields still render to the same string."
- REPLACE "A crypt hash and the lock markers contain no single quote, so the quotes can't break the value." WITH "Neither crypt hashes nor lock markers contain single quotes."
- REPLACE "I compared three packages: the signed stock 4.3.19, a build of the base commit, and a build of this branch." WITH "I compared the signed stock 4.3.19 package with builds of the base commit and this branch."
- REPLACE "On stock and on the base build," WITH "On stock and the base build,"

### Reader

1. This fixes a Salt pillar rendering failure when the first member of the `qubes` group has a locked password. Both GUI pillars need to preserve the password field as a literal YAML string.

2. Anyone with either GUI pillar enabled and an affected password field can find that even unrelated Salt states fail to apply in dom0.

3. It wraps the password field in single quotes in both pillars.

4. YAML otherwise interprets leading `!` and `*` as special syntax. Single quotes are sufficient because neither crypt hashes nor lock markers contain them.

5. I'd check that both pillars render correctly with `!!`, `!$6$...`, `*` and an ordinary password hash, and that the resulting strings match the original fields exactly. I'd also check that an unrelated Salt state applies successfully.

6. I would skim the disclosure: “Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and tested the packages in dom0 of a Qubes OS 4.3.2 test install, with nothing checked by hand.”

7. Yes. Both trace summaries mention only `!!`. I'd open the testing section to see which other password values and pillars were tested, and whether the normal password case still works.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a small fix to how the sys-gui Salt pillars represent a password hash. The title marks it as a low-priority bug.

2. Not stated.

3. It puts quotes around the password hash in the sys-gui pillars.

4. Not stated.

5. Which hash values cause problems today? I'd check that Salt reads the exact hash as a string and that applying the state sets the intended password.

6. None. I read the entire title.

7. Yes. I'd want to see a hash that fails before the change and works afterward. No testing section is visible in the supplied text.
