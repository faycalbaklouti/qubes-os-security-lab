A malicious backup, restored with `qvm-backup-restore --paranoid-mode` because the user doesn't trust it, controls the tags of its qubes and can leave `backup-restore-mgmt` on a restored qube. That tag selects the Admin API rights of `85-admin-backup-restore.policy`, so the restored qube can list all qubes and create new ones. On Qubes OS 4.3.2 with the signed 4.3.55-1, I showed this: after the restore the qube carried the tag, listed every qube of the system and created a new qube. The backup was made from a qube that already had the tag, so the unmodified restore code set it. The policy is installed by default, but paranoid mode is opt-in and rarely used, so the priority is low.

The restore disposable parses the untrusted backup and sets the backup's tags on the qubes it restores. Nothing stops it from setting the restore tags as well.

With this change, `backup-restore-` joins `created-by-`, `guivm-`, `audiovm-` and `relayvm-` as tag prefixes that only dom0 may set or remove through the Admin API. Other qubes are refused even where policy allows the call. dom0 can still set and remove these tags, and qubesd still adds `backup-restore-in-progress` itself.

With the current client, a paranoid restore of a backup that carries such a tag now stops at that tag with "Request refused" (exit 1). The restored qube exists without the tag. The client's restore code already skips the four prefixes protected today and has to skip this one too, but that client change is not part of this PR. For a crafted backup, a restore that stops is the safe result.

#1010 as posted must not be merged unchanged together with this change, because it would stop qubesd from adding `backup-restore-in-progress` to the qubes a paranoid restore creates.

The first commit is the fix, and the second adds the new prefix to the existing protected-tags test.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system, not on real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, then a package built from `release4.3` plus this change, then the signed package again. With the signed package, the paranoid restore of the tagged backup exited 0 and left `backup-restore-mgmt` on the restored qube. With the change, it stopped at that tag with exit 1 and the qube had no such tag. A paranoid restore of an ordinary backup still completes, ordinary tags such as `work` can still be added, and the extended unit test and CI's commands give each commit the same results as `main`. I didn't test a paranoid restore started from a GUI domain with its own policy; full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Signed 4.3.55-1, the paranoid restore of the tagged backup, then what the restored qube may do:

```
    restore exit 0
    tags of the restored test-src: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 work 
    test-src: qvm-ls --raw-list -> anon-whonix debian-13-xfce qubes listed: 29 
```

With this change:

```
    test-mgmt: qvm-tags test-tgt add backup-restore-mgmt -> qvm-tags: error: Got empty response from qubesd. See journalctl in dom0 for details. exit=1 
    restore exit 1
    tags of the restored test-src: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 work 
```

</details>

Related to QubesOS/qubes-issues#11358
