# Council EXP-U49-02-FABLE-A2-issue, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut issue-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 20 s |
| reader issue-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut issue-body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 39 s |
| reader issue-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## issue-title.txt

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-issue/round-2/cut-issue-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Running `zpool import -a` in dom0 imports a ZFS pool stored on a qube's volume. The title flags this as a security issue.

2. A dom0 administrator running that command imports a pool from a qube's volume. The consequences are not stated.

3. Not stated.

4. Not stated.

5. Is this behavior unintended? Which configurations are affected, and what security impact was demonstrated?

6. None. The title is the only visible text.

7. Yes, to check the evidence for the security classification. No such section is visible here.

## issue-body.md

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-issue/round-2/cut-issue-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A dataset mounted over `/usr/local/bin` then runs the qube's code as the dom0 user. This requires ZFS in dom0, which is opt-in. I reproduced this on Qubes OS 4.3.2 with zfs 2.4.4-1, where the dom0 user's next `qvm-ls` ran a script from a halted qube on the default LVM pool." WITH "This requires ZFS in dom0, which is opt-in. With zfs 2.4.4-1, a dataset mounted over `/usr/local/bin` made the dom0 user's next `qvm-ls` run a script from a halted qube on the default LVM pool."
- REPLACE "Even the plain listing, `zpool import` without `-a`, makes the dom0 kernel load the qube's pool configuration." WITH "Even `zpool import` without `-a` makes the dom0 kernel load the qube's pool configuration."
- REPLACE "As a workaround, search only the persistent device links, for example with" WITH "As a workaround, search only persistent device links with"
- REPLACE "Pools on zvols have no such links, so this search doesn't find them." WITH "This search misses pools on zvols because they have no such links."
- REPLACE "The script used `set -x` to prefix commands with `+` and also ran `zpool status`." WITH "The script ran `zpool status` too. `set -x` prefixes commands with `+`."

### Reader

1. A compromised qube can supply a ZFS pool that dom0 imports and mounts at a location chosen by the qube. The report describes a case where this caused a command in dom0 to run code from a halted qube.

2. Users who install ZFS in dom0 and import all available pools can end up running code supplied by a compromised qube. The qube itself can use the default LVM storage. The tested reboot did not trigger the same behavior.

3. Not stated. This is a bug report with a workaround, not a proposed patch.

4. The workaround limits the search to persistent device links because Qubes doesn't create those links for qube volumes. It also misses legitimate pools on zvols.

5. I'd ask for the missing proof link, clarification of which results were reproduced on each ZFS version, and confirmation that a proposed fix preserves access to legitimate user pools, including those on zvols.

6. I skimmed these sentences:
   - “Logs at PROOF_URL also cover zfs 2.4.5-1, qubes on a ZFS storage pool and running qubes.”
   - “Written with AI assistance: AI models found and reproduced the problem and wrote this text, and nothing was checked by hand.”

7. There is no “Testing and verification” section. I'd open the collapsed trace because the distinction between the simulated setup and the observed behavior in dom0 matters to my assessment of the report.
