# QubesOS/qubes-qubes-release#38: facts for the description

Written by Claude Opus 5.5 from the final tree and the proof folder. The prose step writes the PR text from this list; nothing here is the PR text. `PROOF_URL` stands for the permalink of the proof folder's README (`proof-for-publish/QubesOS__qubes-qubes-release__38/README.md`); the publisher replaces it. Every number below is on that page or in the files it lists.

## Security grounds (first in the PR text)

- Attacker: a compromised UpdateVM, the qube that downloads dom0 updates (`sys-firewall` by default). The Qubes threat model treats it as untrusted. It controls which package files it hands to dom0 during a dom0 update. It can't sign anything.
- Boundary: from the UpdateVM into the package set of dom0. The check that dom0 runs on received update packages accepts any key in its RPM database.
- Precondition: an install from an R4.3 ISO, which puts the R4.3 community templates key into that database, and since R4.3.2 also the devel host key; and a compromised UpdateVM during a dom0 update. The attacker can only pick among packages that Qubes OS signed with those keys, for example a devel build of a dom0 package.
- Shown on 15 Dec in a nested Qubes OS 4.3.2 dom0, with the real `sys-firewall` and the real `qubes.ReceiveUpdates` path, the UpdateVM's download script replaced by one that sends a chosen RPM: with stock `qubes-release-4.3-6` dom0 accepted the devel build `qubes-rpm-oxide-0.2.9-1.1.fc41`. After the revision's own timer ran, dom0 refused it (`Error canonicalizing ...`) and still accepted the R4.3 build and a Fedora 41 package.
- Not shown: installing such a package to the end, or harm from one. Nothing was shown for the community templates key beyond its presence.
- Maintainers' view: QubesOS/qubes-issues#11404 has the labels `security`, `P: default`, `C: installer`, `needs diagnosis`, `affects-4.3`. The same class was QubesOS/qubes-issues#8632, fixed in this repository by b2387d6. On QubesOS/qubes-core-admin-linux#254 marmarek prefers to check dom0 updates against the keys of the enabled repositories only. Once that lands, extra keys in rpmdb no longer reach `qubes-dom0-update`; this change then cleans up trust that the database still holds.

## 1. Symptom

A fresh R4.3 dom0 trusts RPM signing keys that no dom0 update repository uses: the R4.3 community templates key (`b8d0b898`), and since R4.3.2 the devel host key (`1cbe626c`). Updates of qubes-release don't remove them.

## 2. Who hits it, and when

Every install from an R4.3 ISO has the community templates key; installs from the R4.3.2 ISO also have the devel host key. They keep them until this update. Systems upgraded from R4.2 can still hold the R4.2-era keys of the list for the reason in 3 (modelled in a container, not on a real upgraded system).

## 3. Cause

- The installer's `50-qubes.ks` runs `rpm --import /etc/pki/rpm-gpg/*`, and qubes-release installs key files there for other purposes: the community templates key for building the installation image (1d1a67f), the devel host key for the devel ISOs (eb9fde6). The installer half is QubesOS/qubes-anaconda#42.
- The `%posttrans` of qubes-release removes old keys with one `rpm -e` of 11 names. `rpm -e` removes nothing when one of its names isn't installed. A fresh R4.3 install has none of the 11, so the cleanup never removes anything there. Shown live (arm 4: `error: package gpg-pubkey-... is not installed` 11 times, all 5 keys kept) and in the container (`r43-stock`: 8 keys before and after).

## 4. The change

- The removal list gets the R4.2, R4.3 and devel community templates keys (`6d5c71b3`, `b8d0b898`, `9f30ddd4`).
- On releases other than devel (`%if "%{dist_version}" != "devel"`) it also gets the devel host key, unless `qubes-repo-devel` is installed when the removal runs. The package is looked up inside the deferred command, not in `%posttrans`, and the devel host key is handled first, right after that lookup.
- Keys are removed one at a time (`rpm -q --quiet`, then `rpm -e`), so a missing key doesn't stop the others.
- Unchanged: the key files the package ships, the keys it imports, and the 5-minute `systemd-run` deferral.
- Branch: one commit on `main` f5da609, commit e00a3b0c8e892ed4aee1b18be960d4ed9300bd62, tree e31c9ca1f3ac2f6f323b33a405bd5efabaa6f0f8. `git diff --shortstat`: `1 file changed, 14 insertions(+), 3 deletions(-)` (PR head b15804d: `1 file changed, 14 insertions(+), 6 deletions(-)`). It cherry-picks unchanged onto `release4.3`.
- The `systemd-run` command is laid out over three lines, in the double-quoted form with backslash-newline continuations that the key scriptlets of qubes-meta-packages use.
- Commit subject, which is also the PR title before the tag: "Remove devel and community templates keys from rpmdb".

## 5. Why this design (only if a maintainer would ask)

- The `%posttrans` of qubes-release is the only code that changes the RPM database of an installed dom0 on update ("Remove them from the package, and from rpmdb on update", b2387d6). The change extends its list.
- The PR's earlier head also filtered which key files `%install` ships. That was a second place deciding what a new install trusts, next to the installer (anaconda#42), and it would drop the next release's key file, which qubes-dist-upgrade imports by name from `/etc/pki/rpm-gpg` (release4.2 ships `RPM-GPG-KEY-qubes-4.3-primary` for `qubes-dist-upgrade-r4.3.sh`). It is gone.
- `qubes-repo-devel` is looked up when the removal runs. The earlier head looked it up in `%posttrans`, 5 minutes before, so a `qubes-repo-devel` installed in that window lost its key (container arm `r43-pr-head-repo-devel-during`). The key scriptlets of qubes-meta-packages check `rpm -q` inside their deferred command the same way. The devel host key goes first in the loop, because the lookup happens when the list is built: with the key last, the other key queries ran in between (84 s in one live run, `earlier-tree/` of the proof folder).
- On a release `qubes-repo-devel` owns the devel key: it imports it in `%posttrans` and removes it in `%postun` (shown live in arm 3).
- `6d5c71b3`: the list already removes the R3 and R4 community templates keys (`0c8231bf`, `4022e393`); 87599ca added the R4.2 release keys but not this one.

Behaviour changes beyond the two keys, each worth at most one clause:

- Systems that still hold some of the 11 old keys lose them now; before, `rpm -e` removed none of them when any one was missing.
- On the devel release (`main`) the devel host key stays and the community templates keys go (container arm `main-revision`).

## 6. Verification

- Built as shipped: this repository's CI jobs `r4.3:prep:sources` and `r4.3:build:host-fc41` with CI's scripts and `builder.yml`, on `main` with the commit, `release4.3` with the commit, and `main` as it is. Differences from CI: podman instead of docker, builder image with `/etc/shadow` at mode 0600. All exit 0. The packaged files equal stock on both branches (25 and 26); the scriptlets differ only in `%posttrans`. CI's install job command, run by hand in its `host-fc41` image: exit 0 on both branches; its only message, the `%posttrans` error of a container without systemd, is the same on the stock build of `main`.
- Live, nested Qubes OS 4.3.2 dom0 (PROOF_URL), each package with its own 5-minute timer:

| Arm | Keys after the qubes-release timer | The UpdateVM sends the devel build |
|---|---|---|
| Stock 4.3-6 | 5: `e99d6ad1` `7f3fada4` `9baef944` `b8d0b898` `1cbe626c` | accepted |
| Revision | 3: `e99d6ad1` `7f3fada4` `9baef944` | refused |
| Stock 4.3-6 again | the same 5 | accepted |

  With the revision the R4.3 build and the Fedora 41 package `tree-2.1.0-6.fc41` were accepted. With the real `qubes-repo-devel` 4.3.9-1 installed after the revision and before its timer, the devel key stayed; removing `qubes-repo-devel` then removed it.
- Container (Fedora 41, the built scriptlets run in timer order): 7 arms in the proof folder. Stock removes nothing from 8 keys; the revision leaves 3; the earlier PR head loses the devel key when `qubes-repo-devel` is installed during the delay, the revision keeps it; `main` with the revision keeps the devel key.

## 7. Limitations

- No devel dom0 was run live; `main`'s build ran only in the container.
- No package signed with the R4.3 unstable key was sent; the key stays in rpmdb in every arm.
- No real system upgraded from R4.2 was tested; the container imported the R4.2-era keys instead.
- The revision went into dom0 from the local file with `dnf --nogpgcheck`, because the CI build is unsigned.

## 8. References

- QubesOS/qubes-issues#11404: the commit ends with the bare reference, because neither this PR nor the installer PR alone fixes every install.
- QubesOS/qubes-anaconda#42: the installer half.
- QubesOS/qubes-core-admin-linux#254: marmarek's design for checking dom0 updates.
- QubesOS/qubes-issues#8632 and b2387d6: the earlier fix of the same class.
- Proof: PROOF_URL.

## 9. Title

"Remove devel and community templates keys from rpmdb [sec:mid]". The kind follows the grounds above; the priority is the PR's today and the judge's to set.

## 10. Who wrote what

- First version (12 Dec, from `RESUBMIT-ATTRIB/attribution.json`): finding by Claude Fable 5.2 (EXP-U1), verification by Gemini 4 Carbon (EXP-U1-ver), patch and text by Claude Opus 5.5 (EXP-U1-sub), no recorded review.
- Revision (15 Dec): decision, plan, code, commit message, builds, tests, proof README and this file by Claude Opus 5.5 (writer gate pick while Fable 5.2 access is constrained; the first code edits and commit at 13:29 to 13:43 UTC came from anthropic/claude-opus-5-5, the layout change and the reworded message at 15:21 UTC from the ai-gateway-anthropic route of the same model; no other model in the session). Reviews: council record `COUNCIL/RESUBMIT-CODE-qubes-release-pr38/` (round 1 plan: GPT 6.3 Astra and Gemini 4 Neon; later rounds as listed in SUMMARY.md).
- Suggested model line for the PR: "Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon and Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon, text by <the prose step's model>." Add any further critic from the later rounds.
