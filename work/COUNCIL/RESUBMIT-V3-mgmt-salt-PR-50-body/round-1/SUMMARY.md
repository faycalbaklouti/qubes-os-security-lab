# Council RESUBMIT-V3-mgmt-salt-PR-50-body, round 1 (prose, QubesOS/qubes-mgmt-salt), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 11 cuts applied, 1 not found | - | - | 37 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-mgmt-salt-PR-50-body/round-1/cut-body-r1.md` (11 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "Whoever prepared an untrusted backup that the user restores with `qvm-backup-restore --paranoid-mode` controls the names of the qubes in it and can call one `disp-mgmt-<target>`." WITH "Whoever prepared an untrusted backup restored with `qvm-backup-restore --paranoid-mode` controls the qube names and can name one `disp-mgmt-<target>`."
- REPLACE "I showed this on Qubes OS 4.3.2, with 4.2.4-1 and with `main`: the restored qube wrote a file as root in the target and received the target's rendered pillar." WITH "On Qubes OS 4.3.2, the restored qube wrote a file as root in the target and received its rendered pillar."
- REPLACE "qubesctl uses any qube named `disp-mgmt-<target>` as the management DispVM for that target." WITH "qubesctl treats any qube named `disp-mgmt-<target>` as its management DispVM."
- REPLACE "qubesctl now always creates a new DispVM, with the same name as before. If the name is taken, qubesd refuses to create the DispVM." WITH "qubesctl now requests a new DispVM under the same name. If the name is taken, qubesd refuses."
- REPLACE "qubesctl then fails for that target before it adds the rules or copies the pillar, and the existing qube stays as it is." WITH "qubesctl then fails for that target before adding rules or copying the pillar, leaving the existing qube untouched."
- DELETE "One behaviour changes."
- REPLACE "I kept the fixed name because the documentation tells users to look for `disp-mgmt-<qube name>` when debugging." WITH "The name stays fixed because the debugging instructions refer to `disp-mgmt-<qube name>`."
- REPLACE "The cleanup now removes it when kill() reports it as not started, so a failed start doesn't block the next run." WITH "Cleanup now removes it when kill() reports it hasn't started, so a failed start won't block the next run."
- REPLACE "If the error propagated, it would replace the SystemExit, and qubesctl would hang until SIGKILL." WITH "Propagating the error would replace SystemExit and hang qubesctl until SIGKILL."
- REPLACE "With 4.2.4-1 and with `main`, the restored qube got root in `work` and received its pillar, and with this change qubesctl refused." WITH "With 4.2.4-1 and `main`, the restored qube got root in `work` and received its pillar. With this change qubesctl refused."
- REPLACE "I didn't test Qubes OS 4.2, or qubesd from core-admin `main`, which cancels a start on kill(), so I think the ignored error doesn't arise there." WITH "I didn't test Qubes OS 4.2 or qubesd from core-admin `main`. The latter cancels a start on kill(), so the ignored error shouldn't arise there."

### Reader

1. A qube restored from an untrusted backup can impersonate a management DispVM and gain root access to another qube. The fix makes qubesctl create its own DispVM and refuse to proceed if the name is already taken.

2. Users who restore an untrusted backup in paranoid mode and later run qubesctl against an existing target qube are affected. The backup author can gain root access to that target and read its rendered pillar.

3. qubesctl requests a fresh DispVM before granting qrexec permissions or copying the pillar. A name collision stops processing for that target. Cleanup also removes a newly created DispVM that failed to start.

4. Creating a fresh DispVM lets qubesd enforce name uniqueness rather than trusting an existing qube by name. Keeping the fixed name preserves the documented debugging procedure.

5. I'd check that cleanup can only remove a DispVM created by the current run, including when two runs overlap. I'd also check whether interrupting startup leaves any temporary qrexec permissions behind and whether the documented recovery steps work in both running and halted states.

6. I would have skimmed these sentences:

   > `main` reused such a leftover.

   > After Ctrl-C early in the DispVM's start, kill() reports the DispVM as not started, and its removal fails once the start completes.

   > Propagating the error would replace SystemExit and hang qubesctl until SIGKILL.

7. Yes. I'd want to see the successful cross-qube access before the fix, the refusal afterward, and a normal management run. The cleanup behavior also warrants checking because a leftover DispVM now blocks subsequent runs.
