# Council MATRIX-REPLY-BEN-OPENQA-20261217, round 1 (reply, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut matrix-reply-ben-openqa-20261217.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 42 s |
| reader matrix-reply-ben-openqa-20261217.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## matrix-reply-ben-openqa-20261217.md

Cut text: `/srv/lanes/council/MATRIX-REPLY-BEN-OPENQA-20261217/round-1/cut-matrix-reply-ben-openqa-20261217.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The restore failures in the 17 Dec R4.3 update run come from a version mismatch." WITH "A version mismatch caused the restore failures in the 17 Dec R4.3 update run."
- REPLACE "None of our backup PRs is merged yet." WITH "None of our backup PRs has merged."
- REPLACE "whose templates still have qubes-core-admin-client 4.3.35." WITH "all still on qubes-core-admin-client 4.3.35."
- REPLACE "It passes in fedora-44-xfce, which has 4.3.36." WITH "It passes in fedora-44-xfce with 4.3.36."
- REPLACE "In the failing runs, qubesd from qubes-core-dom0 4.3.54 refuses" WITH "In those failures, qubesd (qubes-core-dom0 4.3.54) refuses"
- REPLACE "The client side of that change, marmarek's" WITH "The matching client change, marmarek's"
- REPLACE "We're now checking the run's other failures" WITH "We're checking the other failures"

### Reader

1. The December 17 Qubes 4.3 update run exposed a version mismatch between dom0 and the backup restore client in Debian and Whonix templates. Fedora already has the matching client update and passes the restore test. None of the author's backup PRs has merged.

2. Restores in disposable qubes using the affected Debian and Whonix templates try to set a tag that dom0 now protects. The restored qubes lack their backup origin tag, and `qvm-backup-restore` exits with status 1.

3. Client version 4.3.36 skips automatically managed tags when restoring or cloning qubes. The reply proposes building that version for Debian so the affected templates receive it.

4. The newer client already accounts for dom0's stricter tag handling, and the Fedora test passes with it.

5. I'd rerun the three failing tests with 4.3.36 on the same templates and dom0 version. I'd check that the restore exits successfully and the restored qubes have their expected backup origin tags.

6. “That refusal comes from fepitre's "gui: refuse guivm loops, protect guivm, audiovm and relayvm tags", which reached release4.3 on 12 Dec.”

7. There is no “Testing and verification” section. I'd open one to see whether updating the client alone fixes all three failures. The Fedora result supports the diagnosis but doesn't establish that yet.
