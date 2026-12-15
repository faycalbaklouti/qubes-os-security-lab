### Qubes OS release

Qubes OS 4.3.2 (qubes-mgmt-salt-admin-tools 4.2.4-1)

### Brief summary

The author of an untrusted backup controls each restored qube's name and private volume, even after a restore in [paranoid mode](https://github.com/QubesOS/qubes-core-admin-client/blob/9bd168a0688eb48ff711a45994b393adcb1d9945/doc/manpages/qvm-backup-restore.rst#L34-L39). If a name matches the management qube name for a target outside the backup, the next qubesctl run for that target gives the restored qube root access.

Paranoid mode is available only on the command line, not in the [restore dialog](https://github.com/QubesOS/qubes-manager/blob/d7d1016f4cfc72b372456ec4bc69424d2f6fb6fd/qubesmanager/restore.py#L179-L194). I tested it in a KVM VM. The restored qube wrote a file as root in `work`, a throwaway target qube.

### Steps to reproduce

You can check the result without restoring a backup. I shortened the qube and file names throughout. Both linked logs use the original names.

1. Check the [restore log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/logs/restore.log) for `--paranoid-mode`. The backup contained only `disp-mgmt-work`, the management qube name for `work`.
2. Find the first file check in the [unpatched run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/logs/arm-stock.log). `work` was running, but `/tmp/root_proof` didn't exist. The restored qube was halted.
3. Locate the recorded `qubesctl --skip-dom0 --targets=work --show-output test.ping` call. Compare the next file check with the qubesd and qrexec entries.

### Expected behavior

qubesctl should use a [temporary qube](https://doc.qubes-os.org/en/latest/user/advanced-topics/salt.html#configuring-a-qube-s-system-from-dom0). The restored qube shouldn't get root access to `work`.

### Actual behavior

In `work`, `/tmp/root_proof` now contained:

```
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
```

In dom0, qubesd logged the start:

```
INFO: vm.disp-mgmt-work: Starting qube disp-mgmt-work
```

The qrexec policy log shows the call to `work`:

```
qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
```

### Additional information

For the proposed fix see QubesOS/qubes-mgmt-salt#50. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md#environment) describes the setup and results.

To check for unexpected management qubes, run `qvm-ls --raw-list | grep '^disp-mgmt-'` in dom0 when qubesctl isn't running. Compare any names it lists with your restore records before using qubesctl again.

<details><summary>Unpatched Qubes OS 4.3.2, logs/arm-stock.log (names shortened; header, result and cleanup omitted)</summary>

```
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
salt-3007.15-2.fc41.noarch
49163f723d83f6266f708537c1c413b241d629722dc5a301f72cd98dc6ed4f37  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
$ qvm-shutdown --wait work; qvm-start work
[exit 0]
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
[exit 1]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE disp-mgmt-work
disp-mgmt-work|Halted|AppVM|fedora-44-xfce
[exit 0]
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work:
  hi-from-restored-appvm
[exit 0]
--- after the run
$ qvm-run -p -u root work 'cat /tmp/root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
[exit 0]
$ journalctl -u qubesd --since '2026-12-13 16:26:41' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-work: Starting qube disp-mgmt-work
[exit 0]
$ journalctl --since '2026-12-13 16:26:41' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy)' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-work
[exit 0]
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5 and Gemini 4 Neon, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2, text by Claude Fable 5.2, Claude Opus 5.5 and GPT 6.3 Astra.

Written with AI assistance.
