# Council EXP-U49-02-FABLE-A2-issue, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut issue-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader issue-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |
| cut issue-body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 37 s |
| reader issue-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## issue-title.txt

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-issue/round-1/cut-issue-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Running `zpool import -a` in dom0 imports a ZFS pool stored on a qube's volume. The title flags this as a security issue but doesn't explain the impact.

2. Dom0 imports a pool from a qube's volume. Which users are affected and what harm results are not stated.

3. Not stated.

4. Not stated.

5. Under what conditions does this happen? What security boundary is crossed, and what impact was demonstrated? Is there a proposed fix?

6. None. I read the entire title.

7. No. There is no visible “Testing and verification” section.

## issue-body.md

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-issue/round-1/cut-issue-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The problem affects only systems where the user installed ZFS in dom0, which is opt-in." WITH "This requires ZFS in dom0, which is opt-in."
- REPLACE "The qube may be halted. I reproduced this on Qubes OS 4.3.2 with zfs 2.4.4-1, where the dom0 user's next `qvm-ls` ran a script from a halted qube on the default LVM pool." WITH "On Qubes OS 4.3.2 with zfs 2.4.4-1, the dom0 user's next `qvm-ls` ran a script from a halted qube on the default LVM pool."
- REPLACE "On the tested system, a reboot imported only the dom0 pool, from the cache file, and not the qube's pool." WITH "On the tested system, a reboot imported only the dom0 pool from the cache file."
- REPLACE "In the tests, with the test qubes halted," WITH "With the test qubes halted,"
- REPLACE "The proof page has the logs, also for zfs 2.4.5-1, for qubes on a ZFS storage pool and for running qubes: PROOF_URL" WITH "Logs at PROOF_URL also cover zfs 2.4.5-1, qubes on a ZFS storage pool and running qubes."
- REPLACE "The trace comes from a script run with `set -x`, which prints each command after a `+`. It also ran `zpool status`." WITH "The script used `set -x` to prefix commands with `+` and also ran `zpool status`."

### Reader

1. The issue reports that dom0 treats ZFS pools on qube volumes as trusted storage when importing all available pools. A compromised qube can consequently cause dom0 to run its code, even after the qube shuts down.

2. Qubes OS 4.3.2 users who install ZFS in dom0 and import all available pools risk running qube-controlled code as their dom0 user. The qube itself need not use ZFS storage.

3. Not stated. The issue describes the expected behavior and a workaround, but proposes no patch.

4. The report cites QSB-078 as precedent for excluding qube volumes from storage discovery. It doesn't explain how ZFS should implement that exclusion.

5. I'd ask which component should enforce the exclusion, whether legitimate dom0 pools remain discoverable, and whether the workaround covers all supported storage configurations. I'd also want the actual proof link in place of `PROOF_URL`.

6. I would have skimmed these sentences:

   > A shell that ran `qvm-ls` before keeps using `/usr/bin/qvm-ls`, so it needs a new one.

   > dom0 lists and imports the pool from the qube's volume and mounts a dataset over `/usr/local/bin`, so `qvm-ls` in dom0 runs the script from that dataset.

   > Written with AI assistance: AI models found and reproduced the problem and wrote this text, and nothing was checked by hand.

7. There is no “Testing and verification” section. I'd open “Trace of steps 4 to 6” because the distinction between the pool prepared in dom0 and the result observed from the qube's volume matters to the security claim.
