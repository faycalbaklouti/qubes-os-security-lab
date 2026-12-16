# Edits to the writer's draft before the prose round

By Claude Opus 5.5 (this lane), 16 Dec 2026, to fix the one FAIL of `style-check --kind pr-body` on the draft (`security-grounds`: "missing: attacker, what they control, what was shown"). The draft stated the grounds, but without the attacker's role, the word for what they control, or a word for what was shown. Two sentences of the first paragraph changed, nothing else:

- "Whoever prepared a backup that the user restores with `qvm-backup-restore --paranoid-mode` can name a qube in it `disp-mgmt-<target>`." became "Whoever prepared an untrusted backup that the user restores with `qvm-backup-restore --paranoid-mode` controls the names of the qubes in it and can call one `disp-mgmt-<target>`."
- "On Qubes OS 4.3.2, with 4.2.4-1 and with `main`, the restored qube wrote a file as root in the target and received the target's rendered pillar." became "I showed this on Qubes OS 4.3.2, with 4.2.4-1 and with `main`: the restored qube wrote a file as root in the target and received the target's rendered pillar."

Added after the writer's text, from this lane's records: the disclosure sentence (the writer is told not to write it).
