# qubes-doc: a dom0 backup does not save inode flags

The dom0 backup guide now says that a dom0 backup does not save inode flags such as the immutable flag, so they may need to be set again on restored files. The page is `user/how-to-guides/how-to-back-up-restore-and-migrate.rst`, and the new text sits under "Backing up changes to dom0":

> A dom0 backup does not save inode flags, such as the immutable flag set with ``chattr +i``, so set them again on the restored files if you still need them.

`@ben-grande` asked for the note on QubesOS/qubes-core-admin#1030 (24 Dec 2026): "Keep the PR as is. Maybe mention in the docs that inode flags are not saved."

## Why the sentence names dom0 only

`qubes/backup.py` archives the dom0 home directory with GNU tar. On `main` 8e45f31d, lines 447-474 and 711-723, the command is `tar -Pc --sparse ...`. Tag `v4.3.53` has the same code. Restore extracts the archive with `tar -C ... -x`. That code is in `qubes-core-admin-client` main eef200fd, restore.py lines 1929-1951.

GNU tar 1.35 has no option that stores inode flags. Its help output lists `--xattrs` and `--acls`. It also lists `--selinux`. `backup.py` passes none of them.

Qube volumes take another path. `volume.export` is a block device or image file stored whole as `vmN/<volume>.img` (lines 410-421 and 724-746), so flags on files inside a qube stay with the filesystem image. I read this part from the code and did not test it live.

## Evidence

- Live run published for QubesOS/qubes-core-admin#1030 at [`f9fb0954`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__dom0-home-chown/live/B-2-backup-immutable.log#L60-L97): Qubes OS 4.3.2 dom0 with `qubes-core-dom0-4.3.53-1.pr1030.fc41`. Line 60 shows `----i---------e-------` on the original file, and line 97 shows `--------------e-------` on the restored copy. With the released package, a dom0 backup exits 1 at the `chown -R` on the immutable file (arms A and C of the same record). #1030 removes that chown.
- A model of the two tar command lines with GNU tar 1.35 on this host also lost the other inode flags, a, A and d. I did not run it on Qubes OS.
- Read the Docs build with Sphinx 8.1.3 on Python 3.13.18, using `python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . _build/html`:
  - base `main` e1c83cca, tree 03a92ed5: exit 0, 0 warnings ([logs/build-base.log](logs/build-base.log))
  - commit `10932de2`, tree 71f5d4b2: exit 0, 0 warnings ([logs/build-change.log](logs/build-change.log))
- `sphinx-lint` on the page: no problems on base or commit ([base](logs/sphinx-lint-base.txt), [change](logs/sphinx-lint-change.txt)).
- Rendered section: [html/section.html](html/section.html).
- Installed packages: [logs/pip-freeze.txt](logs/pip-freeze.txt).

No new backup run was made for this doc change. The live record above is the published #1030 run.

Files: the patch is in [patch/](patch/), build and lint logs in [logs/](logs/), and the rendered section in [html/](html/).

<!-- models: QubesOS/qubes-doc#dom0-backup-inode-flags -->
## Models

<details><summary>Models used for each step</summary>

| Step | Model |
|---|---|
| Plan, options and the RST sentence | Claude Fable 5.2 |
| Plan council round 1 critic | Gemini 4 Neon (GPT 6.3 Astra returned an invalid answer) |
| Final commit message, PR title/body and #1030 reply | Claude Sonnet 5.6 |
| Patch council round 2, shape round 3 and amended commit-message review | GPT 6.3 Astra (shape: VERDICT ship, BLOCKING none, tree `71f5d4b2`) |
| PR body cut/reader rounds 1-3 and reply cut/reader rounds 1-2 | GPT 6.3 Astra |
</details>
<!-- /models: QubesOS/qubes-doc#dom0-backup-inode-flags -->

Written with AI assistance: plan and RST sentence by Claude Fable 5.2, commit, PR body and reply by Claude Sonnet 5.6, reviews by Gemini 4 Neon and GPT 6.3 Astra, no check by hand.
