# qubes-release: remove unused signing keys from rpmdb on update

Proof for the revision of [QubesOS/qubes-qubes-release#38](https://github.com/QubesOS/qubes-qubes-release/pull/38), run on 16 December 2026. The change is commit `82e72a9` on main (tree `f125f303`). The live run used the same change cherry-picked onto release4.3, where it applies with the same diff, built by CI as qubes-release 4.3-6.1001.

A compromised UpdateVM can get dom0 to accept a package signed with the devel host key on a default R4.3.2 install. The UpdateVM can't sign anything, but it chooses which files dom0 receives as updates. On R4.3, dom0 accepts an update package signed by any key in its RPM database. A fresh R4.3.2 install has two keys there that no dom0 repository uses: the devel host packages key `1cbe626c` and the R4.3 community templates key `b8d0b898`. The installer imports every key file in `/etc/pki/rpm-gpg`, and qubes-release ships the devel host key file since 4.3-5. No devel build was installed here. dom0 only accepted one and offered it as an upgrade.

The revision removes both keys on the next qubes-release update. It keeps the devel host key on the devel release, and when `qubes-repo-devel` is installed at the moment the removal runs. It also removes the keys one at a time: `rpm -e` with several names removes nothing when one of them is missing, and fresh R4.3 installs have none of the 11 old keys in the list. The installer half is [QubesOS/qubes-anaconda#42](https://github.com/QubesOS/qubes-anaconda/pull/42).

## Live run in a Qubes OS 4.3.2 dom0

The UpdateVM is the real `sys-net`, and the transfer uses the real `qubes.ReceiveUpdates` path. To play a compromised UpdateVM, the test bind-mounts a two-line script over `qubes-download-dom0-updates.sh` in `sys-net`. The script sends a chosen RPM. In dom0 each check runs `qubes-dom0-update --clean --downloadonly -y`. Each qubes-release package ran its own `%posttrans` timer, 5 minutes after the install, as on a user's system.

| Arm | Keys in rpmdb after the qubes-release timer ran | The UpdateVM sends the devel build `qubes-rpm-oxide-0.2.9-1.1.fc41` |
|---|---|---|
| 1. Stock `qubes-release-4.3-6` (before the timer) | `e99d6ad1` `7f3fada4` `9baef944` `b8d0b898` `1cbe626c` | accepted, exit 0 |
| 2. Revision `qubes-release-4.3-6.1001` | `e99d6ad1` `7f3fada4` `9baef944` | refused, `Error canonicalizing ...`, exit 1 |
| 3. Revision, then the real `qubes-repo-devel` 4.3.9-1 installed before the timer ran | `e99d6ad1` `7f3fada4` `9baef944` `1cbe626c` | not sent |
| 4. Stock `qubes-release-4.3-6` again (reverted) | `e99d6ad1` `7f3fada4` `9baef944` `b8d0b898` `1cbe626c` | accepted, exit 0 |

In arm 2 the UpdateVM then sent the R4.3 build `qubes-rpm-oxide-0.2.9-1.fc41` and the Fedora 41 package `tree-2.1.0-6.fc41`. dom0 accepted both, and `/etc/pki/rpm-gpg` kept the same five files. In arm 3, removing `qubes-repo-devel` afterwards removed the devel key through that package's own `%postun`. In arm 4 the stock timer removed nothing. Its one removal command printed 11 errors saying a key is not installed. The unit still ended successfully, because the key import runs last.

Before the run, and again at the end, the dom0 had the key set of a fresh R4.3.2 install. The script put it there with `rpm --import /etc/pki/rpm-gpg/*`, the command the installer runs. The [first proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md) shows that state on a bare-metal ISO install. The revision was installed with `dnf --nogpgcheck` from the local file, because the CI build is unsigned. At the end the script put back the stock package (`rpm -V` clean), removed `qubes-repo-devel`, unmounted the stand-in script and left no pending timer.

## Container runs of the built scriptlets

Each arm ran in a fresh Fedora 41 container. Each one imported a key set and installed a qubes-release build with rpm. Then it ran the commands the scriptlets handed to the timer, in the order the timers would fire (`scripts/systemd-run-stand-in`). The "old" set adds three keys that systems upgraded from R4.2 can have: the Fedora 37, R4.2 and R4.2 community templates keys.

| Arm | Package | Keys before | Keys after |
|---|---|---|---|
| r43-stock | released 4.3-6 | fresh R4.3 set and old set (8 keys) | the same 8 keys; `rpm -e` failed on 9 missing names |
| r43-revision | release4.3 with the revision | the same 8 keys | `e99d6ad1` `7f3fada4` `9baef944` |
| r43-revision-repo-devel-during | release4.3 with the revision, `qubes-repo-devel` installed after it | fresh R4.3 set | `e99d6ad1` `7f3fada4` `9baef944` `1cbe626c` |
| r43-pr-head-repo-devel-during | release4.3 with the PR's earlier head, same order | fresh R4.3 set | `e99d6ad1` `7f3fada4` `9baef944`; the devel key is gone although `qubes-repo-devel` is installed |
| r43-revision-repo-devel-before | release4.3 with the revision, `qubes-repo-devel` installed before it | fresh R4.3 set | `e99d6ad1` `7f3fada4` `9baef944` `1cbe626c` |
| main-stock | `main` | every key file in `main` (6 keys) | the same 6 keys |
| main-revision | `main` with the revision | the same 6 keys | `e99d6ad1` `7f3fada4` `9baef944` `1cbe626c`: on the devel release the devel key stays |

## Build

Every package was built with the scripts and builder configuration of this repository's CI pipeline (job `r4.3:build:host-fc41`). Two things differ from CI: podman instead of docker, and a builder image whose `/etc/shadow` has mode 0600 (`scripts/ci-build.sh`). The packages were built before the commit message got its final wording, from `48c75bc` on main and `954066e` on release4.3. Their trees are the same as those of the final commits, so only the changelog entry inside the packages shows the earlier subject. The packaged files are the same as stock on both branches: 25 files on release4.3, 26 on main. The scriptlets differ only in `%posttrans`. Both new scriptlets pass `sh -n` and ShellCheck 0.9.0. Main's scriptlet has no line about the devel key or qubes-repo-devel (`build/compare-builds.log`). Run by hand in the CI image, the command of the install job installs the revision on both branches with dnf exit 0. Its only message is the scriptlet error of a container without systemd, since the scriptlet calls `systemd-run` as the stock one does (`build/install-job.log`).

## Not tested

- A devel dom0. The build of main ran only in the container arms above.
- A package signed with the R4.3 unstable key. The key stays in rpmdb in every arm, but no such package was sent.
- A system really upgraded from R4.2. The container arms imported the R4.2-era keys instead.
- Installing a template after the keys are gone. qvm-template checks each template package against the key file of its repository, imported into a temporary RPM database (`verify_rpm` in [qvm_template.py](https://github.com/QubesOS/qubes-core-admin-client/blob/e0746d6fe3540e4f0e8d62556d931290aa7f1511/qubesadmin/tools/qvm_template.py#L781-L818)). So the keys in the RPM database of dom0 take no part.

## Environment

Qubes OS 4.3.2 with qubes-core-dom0-linux 4.3.26, rpm 4.20.1, dnf5 5.2.17 and systemd 256.17, UpdateVM sys-net. The dom0 runs nested in KVM, with KSM on at the host level. Nothing here depends on timing or memory. The container runs used the Fedora 41 image 432fb3cbc49c with rpm 4.20.1.

## Files

- `live-e2e.log`: the live run, with every command's output and the journal of each timer it waited for
- `scriptlet-arms.log`: the seven container arms
- `key-ids.txt`: the gpg-pubkey name of each key file of the repository, with the branch it comes from
- `build/`: the CI build logs (`ci-build-*.log`), the package comparison and the install job
- `0001-Remove-unused-signing-keys-from-rpmdb.patch`: the change
- `scripts/`: the scripts that produced the logs. The published copies use `/work` for local paths and neutral names for the build host and the run's work folder.

## Am I affected?

```
rpm -qa gpg-pubkey --qf '%{VERSION}  %{SUMMARY}\n'
```

The devel host key is `1cbe626c` and the R4.3 community templates key is `b8d0b898`. If either is listed, you can remove it in dom0. Keep the devel key if you installed qubes-repo-devel on purpose. qvm-template doesn't use the RPM database of dom0 for template keys.

```
sudo rpm -e gpg-pubkey-1cbe626c-6942a63f
sudo rpm -e gpg-pubkey-b8d0b898-663c8aa7
```

Afterwards the first command lists the Fedora 41, R4.3 and R4.3 unstable keys, plus any key you added yourself.

Models used: finding by Claude Fable 5.2, first verification by Gemini 4 Carbon, first patch and PR text by Claude Opus 5.5, the 15 Dec rework and its tests by Claude Opus 5.5, review of that rework by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, this revision with its code, commit message, builds, container arms, install job, live run and this page by Claude Opus 5.5, review of its plan, patch and final tree by GPT 6.3 Astra, PR text by Claude Opus 5.5 with cut-only edits by GPT 6.3 Astra.

Written with AI assistance.

<!-- models: QubesOS/qubes-qubes-release#38 -->
## Models used for each step of QubesOS/qubes-qubes-release#38

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2 (12 Dec) |
| verification | Gemini 4 Carbon (12 Dec) |
| code | Claude Opus 5.5 (writer gate pick while Fable 5.2 access is constrained) |
| tests | Claude Opus 5.5 |
| text | Claude Opus 5.5 (prose_writer.py, clean context), cut-only edits by GPT 6.3 Astra, restorations and the disclosure sentence by Claude Opus 5.5 (this lane) |
| review | GPT 6.3 Astra: plan round (clean), GPT 6.3 Astra: patch round (clean), GPT 6.3 Astra: shape round, VERDICT ship, tree f125f303, GPT 6.3 Astra: prose round (cuts and reader, clean) |
<!-- /models: QubesOS/qubes-qubes-release#38 -->
