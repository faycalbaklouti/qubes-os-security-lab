# QubesOS/qubes-anaconda#42: facts for the description

Written by Claude Fable 5.2 from the final tree and the proof folder, after the shape round. On 15 December Claude Opus 5.5 added the first boot (end of section 6) and updated sections 7, 9 and 10; the tree and the commit are unchanged. The prose step writes the PR text from this list; nothing here is the PR text. Paths starting with `proof/` are inside `proof-for-publish/QubesOS__qubes-anaconda__42/`; the judge replaces them with tracker permalinks after publishing.

## Security grounds (must come first in the PR text)

- Attacker: a compromised UpdateVM, the qube that downloads dom0 updates (sys-firewall by default). The Qubes threat model treats it as untrusted. It controls which package files it hands to dom0 during an update. It can't sign anything.
- Boundary crossed: from the UpdateVM into the package set of dom0. The signature check that dom0 runs on received packages accepts any key in its RPM database, so it accepts a package signed with a key that no dom0 update repository uses.
- Precondition: a fresh install from the R4.3.2 ISO, which is every such install, and a compromised UpdateVM when dom0 updates. The attacker can only pick among packages that already carry such a signature, for example a development build of a dom0 package from the devel repository.
- What was shown on 14 December: three full installs. The released ISO and the installer built from `main` leave five keys in the installed dom0, and the two commands that `qubes-receive-updates` runs accept a devel-signed package there. The installer built from the change leaves three keys, and the first of those commands refuses the package.
- What was shown on 12 December (tracker record, live nested R4.3.2 dom0, real `sys-firewall` and `qubes.ReceiveUpdates`, a stand-in download script): with the five keys `qubes-dom0-update --downloadonly` accepted a devel build that the UpdateVM sent, with three keys it refused it.
- What was not shown: installing such a package to the end, or any harm from one. Nothing was shown for the community templates key beyond its presence.
- Maintainers' view: QubesOS/qubes-issues#11404 carries the `security` label. The same class was QubesOS/qubes-issues#8632 (`security`, `P: major`), fixed in qubes-release by b2387d6. On QubesOS/qubes-core-admin-linux#254 marmarek prefers to check dom0 updates against the keys of the enabled repositories only. Once that lands, extra keys in the RPM database no longer reach `qubes-dom0-update`.

## 1. Symptom

A fresh R4.3 dom0 trusts two RPM signing keys that no dom0 update repository uses: the devel host key and the R4.3 community templates key.

## 2. Who hits it, and when

Every install from the R4.3.2 ISO, and every install from a `main` build. Existing installs keep the two keys until QubesOS/qubes-qubes-release#38.

## 3. Cause

Two things import keys during an install. Anaconda imports the keys listed in the Qubes OS profile (the Fedora 41 key and the R4.3 release key). Later the post-script `50-qubes.ks` runs `rpm --import /etc/pki/rpm-gpg/*`. The qubes-release package installs key files in that directory for other purposes: the devel host key for the devel ISOs (eb9fde6, QubesOS/qubes-issues#10973) and the community templates key for building the installation image (1d1a67f).

## 4. The change

- `qubesos.conf` lists the Fedora 41 key, `RPM-GPG-KEY-qubes-$releasever-primary` and `RPM-GPG-KEY-qubes-$releasever-unstable`. `50-qubes.ks` is deleted, with its `Source8:` line and its `%{SOURCE8}` argument in `anaconda.spec.in`.
- Branch: one commit on `main` 388f85b, commit f779c62d15d153ba98283b482c27aa765aae0755, tree `28bbc58b49364b4fd348c574f41aa2049194369d`. `git diff --shortstat`: `3 files changed, 3 insertions(+), 8 deletions(-)` (PR head a068a9a: `1 file changed, 8 insertions(+), 1 deletion(-)`).
- None of the PR head's lines is kept. Its eight added lines are a loop in the post-script, and the revision deletes the post-script.
- Commit subject, which is also the PR title before the tag: "Import only the RPM keys that dom0 update repositories use".

## 5. Why this design (only if a maintainer would ask)

- One importer instead of two. The list stays where marmarek keeps the key paths (7960cc5, "Update dom0 GPG key paths"). He replaced a post-script by Anaconda's own mechanism before and deleted the script (9dc9cf4).
- Removing the two key files from qubes-release alone would leave the glob, and the next key file added there would be trusted again. That is how QubesOS/qubes-issues#8632 came back.
- The unstable key stays, because fresh installs have it today and `--enablerepo=qubes-dom0-unstable` needs it. The qubes-release scriptlet imports the same three keys on updates.
- `$releasever` instead of `4.3`, because `main` builds the devel installer. Anaconda replaces it with `VERSION_ID`, so a devel install gets the devel host key that the devel repository signs with.
- The opt-in devel repository for R4.3 doesn't need the installer's import. Its package `qubes-repo-devel` imports the devel host key in its own scriptlet and removes it on uninstall (`proof/opt-in-devel-repo-package.txt`, read from the released package).

Behaviour changes beyond the two keys, each worth at most one clause:

- A devel install logs one `Failed to import the GPG key.` and continues, because qubes-release ships no devel unstable key file.
- A key file that a custom kickstart's `%post` puts into `/etc/pki/rpm-gpg` is no longer imported by the installer. The kickstart has to import it itself.
- A devel install no longer gets the R4.3 keys and the two community templates keys.

## 6. Verification

Built as shipped: CI's own prepare and build scripts for this repository (`./qb -c anaconda package fetch`, then `./qb -c anaconda -d host-fc41 package build`) on the final tree, exit 0, 15 RPMs. Deviations from CI: podman instead of docker, and a copy of the builder image with a readable `/etc/shadow` (`proof/build/builder-job.log`, `proof/scripts/ci-build.sh`). The installs used RPMs from an `rpmbuild -ba` of the same tree; the Qubes OS profile and the post-scripts are byte-identical in both builds (`proof/build/files-compared.txt`).

Run: three unattended installs of the R4.3.2 ISO in a KVM VM (Xen 4.19.5, 4 vCPUs, 8 GB, 40 GB NVMe disk), same kickstart, default package set, default encrypted partitioning. The arms with a rebuilt installer use a copy of the ISO's installer image with that build's anaconda files. A second boot of the installer reads each installed disk. Full table: `proof/README.md`; one `collect.log` per arm under `proof/installs/`.

| Installer | Keys in the installed dom0 | A devel-signed package, checked the way dom0 checks an update |
|---|---|---|
| ISO as released | 5: Fedora 41, R4.3, R4.3 unstable, devel host, community templates | accepted |
| ISO with the installer built from `main` (this is also the reverted tree) | the same 5 | accepted |
| ISO with the installer built from the change | 3: Fedora 41, R4.3, R4.3 unstable | refused |

Decisive lines of the third arm (`proof/installs/changed-build/collect.log`):

```
== keys in the RPM database of the installed system
7f3fada4  Mon Dec 14 17:22:43 2026  Qubes OS Release 4.3 Signing Key public key
9baef944  Mon Dec 14 17:22:43 2026  Qubes OS Release 4.3 Unstable Signing Key public key
e99d6ad1  Mon Dec 14 17:22:43 2026  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
$ rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
Error canonicalizing file: No key available!
exit 1
```

What keeps working, the same in all three arms:

- The other three post-scripts: hostname `dom0`, default target graphical, initial setup enabled, four template packages copied.
- `rpmkeys -K` accepts a Fedora package, an R4.3 package and an R4.3 unstable package.
- The two commands of `qubes-receive-updates` accept an R4.3 build.
- The verification function of qvm-template accepts the copied Whonix gateway template with its own key file.

Devel, in a Fedora 41 container with the built `anaconda-core` RPM and the devel repository's `qubes-release-4.4-0.1.9`: Anaconda's own import task with the installed profile, three arms (`proof/keytest/`).

| Build | Keys on R4.3 | Keys on devel | Result |
|---|---|---|---|
| `main` | 5 | 6 | fail |
| the change | 3 | 2: Fedora 41, devel host | pass |
| the change reverted | 5 | 6 | fail |

First boot, regression (`proof/first-boot/`, section "First boot with the changed build" of `proof/README.md`): a fourth install with the changed build (same kickstart and stage-2 image, 100 GB disk), then the installed system booted in a KVM VM (8 vCPUs, 12 GB, invariant TSC; the installed system's own Xen, kernel and initramfs with the arguments of its default GRUB entry), and initial setup with every default, on 14 and 15 December.

- dom0 has the same three keys, all imported during the install.
- Initial setup ran `qvm-template install --nogpgcheck` for the four copied templates, and `qvm-template` lists all four as installed.
- Every default qube exists. sys-net, sys-firewall, sys-usb and sys-whonix run. The default template, default net qube, update qube, clock qube and default disposable template are set. Initial setup ended with `Initial Setup finished successfully, disabling`.
- One error in that run: the whonix-workstation-18 template, started for its post-install step, didn't connect to qrexec within 60 seconds (`Start failed: Cannot connect to qrexec agent for 60 seconds`). The template is installed and listed.
- An earlier run in a VM without an invariant TSC is kept in `proof/first-boot/earlier-run/`. There the HVM qube sys-net stalled early in its kernel boot, so the network step of initial setup failed, while each template answered qrexec in its post-install step. The same disk, booted again with an invariant TSC, started all four system qubes and showed the same three keys and four templates.

Decisive lines (`proof/first-boot/state.log`):

```
== keys in the RPM database of dom0
7f3fada4  Mon 14 Dec 2026 10:22:53 PM UTC  Qubes OS Release 4.3 Signing Key public key
9baef944  Mon 14 Dec 2026 10:22:53 PM UTC  Qubes OS Release 4.3 Unstable Signing Key public key
e99d6ad1  Mon 14 Dec 2026 10:22:53 PM UTC  Fedora (41) <fedora-41-primary@fedoraproject.org> public key

== initial setup
initial-setup.service: enabled=disabled active=inactive result=success
...
== templates that qvm-template lists as installed
Installed Templates
debian-13-xfce         0:4.3.0-202609140233  @commandline
fedora-44-xfce         0:4.3.0-202609140233  @commandline
whonix-gateway-18      0:4.3.0-202607021547  @commandline
whonix-workstation-18  0:4.3.0-202607021744  @commandline
```

## 7. Limits (at most one belongs in the visible text)

- No devel ISO install. The devel case rests on the container run.
- No complete `qubes-dom0-update` run on the newly installed systems. The first-boot VM had no network, and the three installs were read from a second installer boot. The 12 December record has that run on a dom0 with the same three keys.
- No real hardware and no UEFI boot through GRUB.
- `release4.3` was not built. The commit cherry-picks there unchanged.
- KSM was on at the KVM host. It does not bear on these results.

## 8. References

- Issue: QubesOS/qubes-issues#11404. The commit ends with the bare reference. The PR text should not say `Fixes`: the issue names two fixes, this PR and QubesOS/qubes-qubes-release#38, and closing it on this merge would be early.
- `Related to QubesOS/qubes-core-admin-linux#254`, with one sentence: that PR changes which keys `qubes-dom0-update` checks, this one decides which keys the RPM database of a new install holds.
- QubesOS/qubes-qubes-release#38 removes the two keys from existing installs.
- Precedents: qubes-anaconda 7960cc5 and 9dc9cf4, qubes-release b2387d6, 1d1a67f and eb9fde6.
- Earlier record of 12 December: tracker `proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/` at 7791020.

## 9. Notes for the prose step and the judge

- The PR body now on GitHub describes the post-script loop and a container run of its `%post` body. Neither exists any more. Write the text again from this list.
- Title: the commit subject plus the tag. The kind stays `sec` (maintainers' `security` label, grounds above). The priority is the judge's. With QubesOS/qubes-core-admin-linux#254 in view, what this PR adds alone is small, which speaks for the lower end.
- The repository's merged PR descriptions have a median of 13 visible words, and maintainers point to the commit message. The commit message carries the reasoning, so the PR text can be short: grounds, one sentence on the change, the verification sentence with the proof link, the folds, the trailers.
- Ready-made folds: `proof/traces.md` (59 KB, six folds; the sixth is the first boot). GitHub takes at most 65,536 characters in a PR body, so with every fold in, the visible text and the trailers have about 6 KB.
- The proof README links the 12 December record with a relative path, `../QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md`. That works if the folder is published next to it under `proofs/`.
- The kickstart in the proof folder contains a passphrase and a password. Both are throwaway values of the test VM and may trip a secret scan. The password also shows in one failed login on a text console of the first-boot run (`proof/first-boot/journal.txt`, `proof/first-boot/boot/serial.log`), where it was typed into the user name field.
- Tracker note, not part of this PR: qubes-release on `main` ships no `RPM-GPG-KEY-qubes-devel-unstable`, although its repository file names it (`tracker-notes/qubes-release-devel-unstable-key.md` in the lane folder).

## 10. Who did what

- First version (12 Dec), from the attribution study `RESUBMIT-ATTRIB/attribution.json`: finding by Claude Fable 5.2 (EXP-U1), verification by Gemini 4 Carbon (EXP-U1-ver), patch by Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5 (EXP-U1-sub), no recorded review.
- Revision (14 Dec): code, commit message, plan, harness, the three installs, the proof README and this list by Claude Fable 5.2, checked in the lane transcripts. Since 18:49 UTC it is reached through `ai-gateway-anthropic` instead of `anthropic`. One turn of the lane ran on Gemini 4 Neon (18:20 to 18:21 UTC) and wrote nothing.
- First boot (14 Dec 22:16 UTC to 15 Dec 10:40 UTC): the install, the start of the first boot and its scripts by Claude Fable 5.2; the disk passphrase and the clicks through initial setup (14 Dec 23:00 to 23:02) by Claude Opus 5.5; the login and state collection (15 Dec 09:55 to 10:01) by Claude Fable 5.1; copying the results off the data disk (15 Dec 10:39) and the proof folder's first-boot part by Claude Opus 5.5. One read-only status turn (14 Dec 22:28) ran on GPT 6.3 Astra after a refusal and changed nothing.
- 15 Dec updates: the first-boot section of the proof README, its fold in `traces.md` and the changes to this list by Claude Opus 5.5.
- Council critics, plan round, three patch rounds and the shape rounds: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5.
- For the model line: finding by Claude Fable 5.2, verification by Gemini 4 Carbon (12 Dec) and Claude Fable 5.2 (14 Dec), with Claude Opus 5.5 and Claude Fable 5.1 for parts of the first boot, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by the model of the prose step.
