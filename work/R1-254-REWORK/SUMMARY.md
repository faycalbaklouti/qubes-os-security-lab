# R1-254-REWORK: rework of the #254 keyring revision (QubesOS/qubes-core-admin-linux#254)

Lane dir: aws:/srv/qubes-lab/runs/completion-20261212/R1-254-REWORK/. Worked 2026-12-14 04:45-06:25 UTC on
claude-opus-5-5 (no refusals, no subagents, no other model). Nothing was pushed, posted or mailed, and nothing went
to Matrix.

## Result

The held revision `bd41250` (judge JQ-R1, gate 2) is replaced by commit
`cda98ad40936f585141cd37eddcd58ad72deab1c` (tree `50ac86da3f338e0751bb4390529821f17635e397`, unsigned, author and
committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, parent upstream main `f2120f69f8fa`).
It replaces #254's current single commit `fd8c3383` (force-push with lease, as in R1's judged plan), because the
lock-only change is fully superseded by the keyring design; stacking it on `fd8c3383` would make the PR add the
directory lock and then remove it.


## What the commit changes against the held draft

The key export now sees the same options as the UpdateVM's dnf. qubes-dom0-update passes its unchanged `UPDATEVM_OPTS`
to a new helper, `dom0-updates/qubes-export-repo-keys` (installed as `/usr/lib/qubes/qubes-export-repo-keys`, next to
qubes-check-reboot-required), which keeps `--enablerepo`, `--disablerepo`, `--enable-repo`, `--disable-repo`,
`--repo`, `--repoid`, `--releasever`, `--setopt` and `--setvar` in their order and runs `dnf --dump-repo-config` on
`/etc/yum.repos.d` with them. qubes-dom0-update's option loop is back to main's (R1's `REPO_OPTS` is gone), so
`YUM_OPTS`, `UPDATEVM_OPTS` and `QVMTEMPLATE_OPTS` are as today. `keyring.asc` gets mode 0644 (the judge's optional
point), and a failing dnf stops the helper with dnf's own error. R1's qubes-receive-updates half is unchanged.

The brief preferred reusing the whole option list. That doesn't work with dnf5 (`checks/logs/dnf-dump-probe.log`,
dnf5 5.2.17 and 5.4.9): without a command, `--dump-repo-config` rejects command options such as `--allowerasing`
(exit 2), which qubes-dist-upgrade passes; with the command, dnf5 prints the configuration and then runs the command
(the probe's `downgrade tzdata` and `remove foo` went on). So the helper takes the same list and keeps only the global
options that change repositories, their release or their variables. An option outside that allow-list can only leave
a key out, never add one.

New test: `vmupdate/tests/test_export_repo_keys.py`, 14 cases in the style of test_check_reboot_required.py (a `dnf`
wrapper on PATH runs the real dnf5 on a test repository file). Diff: qubes-dom0-update +12, new helper +50,
qubes-receive-updates +24/-2 (R1's), spec +3, test +178.

## Proof

Published: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e94171e5e251094a6d3a5c1e85a69cb6c4921a/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md
(proof folder replaced in place; R1's record of `bd41250` stays at tracker commit `64a5a151`).

Live, in a private nested 4.3.2 lab (KSM on at L0), RPMs built from main, `bd41250` and `cda98ad` plus stock 4.3.26,
with an UpdateVM stand-in that sends what the test names:

| Case | stock / main | held draft bd41250 (and again after the commit) | this commit |
|---|---|---|---|
| unsolicited, devel-signed, unstable-signed packages; 4 parallel transfers | accepted; 4 unpackers with tracebacks | refused; one transfer at a time | refused; one transfer at a time |
| qubes-dist-upgrade STAGE 2, `--releasever=4.4`, qubes-release signed with a stand-in R4.4 key placed and imported first | accepted | refused (keyring had only the 4.3 and Fedora keys) | accepted (keyring had the stand-in and Fedora keys) |
| the same package during a plain update | accepted | refused | refused |
| `--repo=`, `--repoid=`, `--setopt=...enabled=1` for qubes-dom0-unstable, unstable-signed package | accepted | refused | accepted |
| umask 077 | accepted | refused: keyring 0600, PermissionError | accepted, keyring 0644 |

Three arms: the security cases go stock (accept) -> commit (refuse) -> main reinstalled (accept); the draft's defects go
draft (refuse) -> commit (accept) -> draft reinstalled (refuse). Must-keep-working list with the real download script,
same on main and the commit: updater-GUI-style tzdata update, `--enablerepo=qubes-dom0-current-testing`, STAGE 2 with
`--releasever=4.3` (update and reinstall), `--check-only`; the keyring is gone after each run.

Container checks (aws, `checks/logs/`): the new tests pass 14/14 in the GitLab CI image (Fedora 45, dnf5 5.4.6) and in
Fedora 41 (dnf5 5.2.17); the draft's selection rule fails 8 of them and each other mutant fails its own case; CI lint
(black -l80, pylint-3 10.00/10), `run-tests.sh` (45 -> 59 passed) and mypy are clean; shellcheck findings in
qubes-dom0-update are the same as main's and none in the helper. The UpdateVM's own `qubes-download-dom0-updates.sh`
(release4.3) with a recording dnf5 wrapper matches the keyring on 15 of 15 command lines in Fedora 41 and 44 (the
draft: 7 of 15). release4.3: the commit doesn't cherry-pick (qubes-dom0-update and spec conflicts); no backport PR, the
reply offers one.

Not covered: real hardware, a real R4.4 upgrade (no R4.4 key or repository exists; stand-in key), the 4.4-agent
progress-reporting path, dnf4 UpdateVMs. The last arm's S6 and closing S1 didn't run because the UpdateVM stopped
answering qrexec at ~06:08Z (both ran on the draft in its first arm).

## Queue item

`/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/R1-254-keyring-revision-v2.json` (kind pr-revision, no
`not_before`; copy in `254/`). Planned files in `254/`: `push.md` (force-push with lease against `fd8c3383`, sign with
C639016166787AC6, tree `50ac86da` must not change), `pr-title.txt`
(`dom0-update: verify packages with the enabled repos' keys only [sec:mid]`, per JQ-R1's priority note),
`pr-body.md` (60,531 characters, 4 folds, "Related to QubesOS/qubes-issues#11404", AI line last), `reply-254.md`
(two short paragraphs, AI line last), `design-254.md` (notes for the judge), the bundle and the patch. Rechecked at
06:22Z: #254 head `fd8c3383`, upstream main `f2120f6`. The held item R1-254-keyring-revision stays held (its manifest
is still in `items/`, claimed by JQ-R1); this item supersedes it. The independent clarity judgement and the
maintainer-view review are the judge's, since this lane ran no subagents.

## Public actions

Two tracker pushes, both logged in ACTIONS.md: `c3e94171` (the proof folder) and `59254a2` (its row in
`proofs/README.md`). Nothing was posted on GitHub PRs or issues, nothing was mailed, nothing went to Matrix.

## Lab, hosts and clean-up

- Private nested lab `r1v2` on aws4 (6 vCPU, 14 GiB, overlay on base-20261212), booted 2026-12-14T05:02Z, dom0 boot_id
  `dc06f715-8bb8-4f57-afd0-fb617ae0ad11`, KSM on at L0. In-lab changes: lab settings (`labfix.sh`), qubes-utils and
  qubes-utils-libs 4.3.20 and python3-libdnf5 from current-testing (stock tooling), the stand-in R4.4 key in
  `/etc/pki/rpm-gpg` and dom0's RPM database, and the package swaps logged in `logs/SWAP.log`. The lab is destroyed at
  the end (see the teardown log), so nothing was restored inside it.
- Build host aws2 ran the first round of unit checks, the dnf5 probe and the test-package preparation (key and
  re-signed package). At ~05:30Z it stopped accepting our ssh key (`Permission denied (publickey,password)` with the
  same key that worked minutes earlier), so its copies of those logs and its work dir `/srv/r1-254-rework` could not be
  read or removed. The checks were rerun on aws with the same scripts and commit (`checks/logs/`); the stand-in key and
  the re-signed package used in the lab are kept in this lane dir (`lab/RPM-GPG-KEY-qubes-4.4-primary`,
  `lab/r44/qubes-release-4.3-6.fc41.noarch.rpm`; the private key was never stored), and their sha256 and signature
  lines as captured are in `checks/test-packages-output.txt`. Someone with
  access to aws2 should remove `/srv/r1-254-rework` there (about 18 MB: test packages and trees).
- Two bugs in my own harnesses, both fixed before any shown result: the phase driver skipped the first main phase's
  stand-in set (`install-build.sh` returned 1 when the helper was absent; main's stand-in column comes from the second
  main phase), and the first equivalence run fed the rework's helper an empty option list (the sourced option loop
  had shifted the arguments away; rerun after the fix).


## Follow-ups outside this lane

- aws2 stopped accepting our ssh key at ~05:30Z on 14 Dec. Whoever manages that host should check access and remove
  `/srv/r1-254-rework` there.
- R1's original manifest `JUDGE-QUEUE/items/R1-254-keyring-revision.json` is still in `items/` (claimed and held by
  JQ-R1). The judge that takes v2 may want to move it so nobody pushes `bd41250`.

## Lane dir

`src/` (clones; branch `r1-keyring-v2` = `cda98ad`), `build/` and `work/` (scripts and drafts), `rpms/` (main, bd41250
and rework builds), `logs/` (build logs), `checks/` (unit checks, probe, equivalence, test packages), `lab/` (lab logs,
the stand-in public key and the re-signed qubes-release), `proof/` (the published folder), `254/` (queue files),
`lab-teardown.log`.
