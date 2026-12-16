# A qube restored in paranoid mode keeps backup-restore-mgmt and its Admin API rights (Qubes OS 4.3)

This is the run behind [QubesOS/qubes-issues#11358](https://github.com/QubesOS/qubes-issues/issues/11358). The fixes are [QubesOS/qubes-core-admin-client#543](https://github.com/QubesOS/qubes-core-admin-client/pull/543), which removes the tag when the restore ends, and [QubesOS/qubes-core-admin#1032](https://github.com/QubesOS/qubes-core-admin/pull/1032), which lets only dom0 set or remove `backup-restore-*` tags.

## Result

A backup lists a qube that carries the `backup-restore-mgmt` tag. After `qvm-backup-restore --paranoid-mode`, the restored qube still has the tag with the stock client, and `admin.vm.List` from that qube lists every qube. With the client built from #543, the same restore leaves no such tag, and the same call gets `Request refused`.

| | stock 4.3.36 | 4.3.36 with #543 |
|---|---|---|
| restore | exit 0 | exit 0 |
| tags of the restored qube | `audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12` | the same, without `backup-restore-mgmt` |
| `qrexec-client-vm dom0 admin.vm.List` in the restored qube | lists `dom0 class=AdminVM ...` and the other qubes | `Request refused` |

## How it was run

The run was on 12 Dec 2026, on a bare-metal Qubes OS 4.3.2 test machine: Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`. KSM was off in dom0, and nothing in this test depends on memory sharing. The restored qubes were based on `fedora-44-xfce`.

The backup was made in dom0 from a qube tagged `backup-restore-mgmt`, so the backup's qube list carries the tag. The restore disposable parses the backup unchanged and sets the tag on the restored qube through `admin.vm.tag.Set`. Whoever controls the system that made the backup controls this list.

For each client (the signed 4.3.36 RPMs, then 4.3.36 with the #543 commit cherry-picked and built as RPMs):

```
qubes-prefs management_dispvm <disposable template>
qvm-backup-restore --paranoid-mode --auto-close --passphrase-file pass -d <storage qube> /home/user/bk/qubes-backup-2026-12-12T094930
qvm-run -p <restored qube> 'qrexec-client-vm dom0 admin.vm.List'
```

Key lines from the log (the restored qube's name is replaced by `restored-qube`):

```
[14:25:40] [before] tags of restored restored-qube: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12 
[14:25:48] [before] from restored restored-qube: qrexec-client-vm dom0 admin.vm.List => 0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
[14:26:24] [after] tags of restored restored-qube: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12 
[14:26:32] [after] from restored restored-qube: qrexec-client-vm dom0 admin.vm.List => Request refused
```

At the end the signed 4.3.36 packages were reinstalled (`rpm -V` clean), `management_dispvm` was reset and the restored qubes were removed.

## Not covered

- A restore disposable modified by an attacker was not tried. The tag came from the backup's qube list, and the unmodified restore code set it.
- No effect beyond `admin.vm.List` was tried from the restored qube.
- The exact `main` head of the client was not installed, because it needs a 4.4 dom0. The #543 commit cherry-picks cleanly onto 4.3.36.

## Files

The complete log is [`raw/run-c543c.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd4738b4c79bb6e577852dd62aece31ed8cc2d2c/proofs/QubesOS__qubes-core-admin-client__543/raw/run-c543c.log) in the test record of #543. Earlier attempts and their failure cause are described in that record's [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd4738b4c79bb6e577852dd62aece31ed8cc2d2c/proofs/QubesOS__qubes-core-admin-client__543/README.md).

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification including this run by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, earlier review and kind review by Claude Opus 5.5, issue text and this page by Claude Opus 5.5, review of the issue text by GPT 6.3 Astra.

Written with AI assistance: AI models ran the restores and wrote this page, with no step done by hand.

<!-- models: QubesOS/qubes-issues#11358 -->
## Models used for each step of QubesOS/qubes-issues#11358

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Opus 5.5, Gemini 4 Neon |
| verification | Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Carbon |
| review | Claude Opus 5.5 (earlier), kind review Claude Opus 5.5 (SEC-KIND-XFAM, sec:low); text review GPT 6.3 Astra (council rounds 1 to 3) |
| text | Claude Opus 5.5 (prose_writer.py writer, plus lane edits by Claude Opus 5.5 after each council round) |
| plan | Claude Opus 5.5 (PLAN.md); plan critique GPT 6.3 Astra (council round 2) |
| cuts | GPT 6.3 Astra (council cut passes) |
<!-- /models: QubesOS/qubes-issues#11358 -->
