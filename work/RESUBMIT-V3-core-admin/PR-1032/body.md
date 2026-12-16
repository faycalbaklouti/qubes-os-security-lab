A malicious backup, restored with `qvm-backup-restore --paranoid-mode` because the user doesn't trust it, controls the tags of its qubes and can leave `backup-restore-mgmt` on a restored qube. That tag selects the Admin API rights of `85-admin-backup-restore.policy`, so the restored qube can list all qubes and create new ones. On Qubes OS 4.3.2 with the signed 4.3.55-1, I showed that the restored qube kept the tag, listed all qubes and created a new one. The source qube already had the tag, so the unmodified restore code set it. The policy is installed by default, but paranoid mode is opt-in and rarely used, so the priority is low.

The restore disposable parses the untrusted backup and applies its tags to restored qubes, including the restore tags themselves.

Only dom0 may now set or remove `backup-restore-` tags through the Admin API, as with the four existing protected prefixes. Other qubes are refused even where policy allows the call. qubesd still adds `backup-restore-in-progress` itself.

With the current client, a paranoid restore now stops at the first such tag with "Request refused" (exit 1). The restored qube exists without the tag. The client already skips the four protected prefixes and must skip this one too in a separate change. Stopping is safe for a crafted backup.

Don't merge #1010 unchanged alongside this fix: it would prevent qubesd from adding `backup-restore-in-progress` to qubes created by a paranoid restore.

<details><summary><strong>Testing and verification</strong></summary>

I tested three times on nested Qubes OS 4.3.2, not real hardware: the signed `qubes-core-dom0` 4.3.55-1, then a package built from `release4.3` plus this change, then the signed package again. The paranoid restore of the tagged backup exited 0 with the signed package, leaving `backup-restore-mgmt` on the restored qube. With the fix, it stopped at that tag (exit 1), leaving the qube without it. A paranoid restore of an ordinary backup still completes, ordinary tags such as `work` can still be added, and the extended unit test and CI's commands give each commit the same results as `main`. I didn't test a paranoid restore started from a GUI domain with its own policy; full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__1032-r3/README.md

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

Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.
