### Qubes OS release

R4.3 (`qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`)

### Brief summary

An attacker who controls a backup can give a qube restored from it restore-only rights in the Admin API of dom0, such as listing all qubes and creating qubes. The backup only has to list the tag `backup-restore-mgmt` for that qube. The restore copies it like any other tag, and nothing removes it until the next paranoid restore starts. This matters for backups that the user doesn't trust, which are restored with `--paranoid-mode`, a mode that is off by default.

I tested this on Qubes OS 4.3.2 with `--paranoid-mode`. The restored qube kept the tag, and dom0 answered its `admin.vm.List` call with a list that starts with dom0 and a template. I didn't test creating a qube.

### Steps to reproduce

In dom0, with a test AppVM, a second qube to hold the backup, and a file that contains the passphrase:

1. `qvm-tags test-appvm add backup-restore-mgmt`
2. `qvm-backup --passphrase-file pass -d backup-qube /home/user/bk test-appvm`
3. `qvm-remove --force test-appvm`
4. `qvm-backup-restore --paranoid-mode --auto-close --passphrase-file pass -d backup-qube /home/user/bk/<backup file>`
5. `qvm-run -p test-appvm 'qrexec-client-vm dom0 admin.vm.List'`

Steps 1 and 2 make a backup that lists the tag, as a backup from an attacker would. Steps 4 and 5 are the commands of the run. Its record describes the tagging and the backup in words, so steps 1 to 3 are my wording of them.

### Expected behavior

The restored qube doesn't have the tag, and step 5 is refused. [The restore policy](https://github.com/QubesOS/qubes-core-admin/blob/v4.3.53/qubes-rpc-policy/85-admin-backup-restore.policy#L4-L12) reserves these rights for the disposable that runs the restore.

### Actual behavior

The restored qube has the tag, and dom0 answers step 5. The log records only the start of the reply, and `[before]` marks the run with the stock client:

```text
{{ACTUAL}}
```

### Additional information

Two open PRs fix this. QubesOS/qubes-core-admin-client#543 removes the tag when the restore ends. QubesOS/qubes-core-admin#1032 lets only dom0 add or remove `backup-restore-*` tags.

The restore copies the tags in [`restore.py`](https://github.com/QubesOS/qubes-core-admin-client/blob/v4.3.36/qubesadmin/backup/restore.py#L2150-L2164). By the same code a normal restore will copy the tag too, which I didn't test.

<details><summary>Trace: paranoid-mode restore with the stock client, tags of the restored qube and its call</summary>

Excerpt of the raw log of the run. I replaced the names of the test qubes with role names.

```text
{{FOLD}}
```

Record of the run, with the raw log `raw/run-c543c.log`: PROOF_URL

</details>

Models used: finding by unknown (original), Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
