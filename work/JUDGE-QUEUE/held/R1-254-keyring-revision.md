# R1-254-keyring-revision: held (judge JQ-R1, 2026-12-14 ~04:20 UTC)

Decision: held. Nothing was pushed, signed, edited or posted on GitHub, so there is nothing to log in ACTIONS.md.
QubesOS/qubes-core-admin-linux#254 stays at head `fd8c3383` with its current title and body.

## Failed gate: maintainer-view review (gate 2)

The revision (`bd41250`) builds `keyring.asc` from `dnf --dump-repo-config` with only the caller's `--enablerepo` and
`--disablerepo` (`REPO_OPTS`). The UpdateVM's dnf gets every dnf option the caller passed (`UPDATEVM_OPTS`). Three
options that change which repositories or keys dnf uses fall into the generic `-*)` case, so the two sides disagree
and qubes-receive-updates then refuses packages the caller asked for:

| Call (revision's own argument loop) | The UpdateVM's dnf uses | keyring.asc gets |
|---|---|---|
| `--clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release` | `RPM-GPG-KEY-qubes-4.4-primary` | `RPM-GPG-KEY-qubes-4.3-primary` only |
| `--repo=qubes-dom0-unstable` | only `qubes-dom0-unstable` | the primary key only |
| `--setopt=qubes-dom0-unstable.enabled=1` | `qubes-dom0-current` and `qubes-dom0-unstable` | the primary key only |
| control: `--enablerepo=qubes-dom0-unstable` | `qubes-dom0-current` and `qubes-dom0-unstable` | primary and unstable keys (correct) |
| control: export with `REPO_OPTS=( --releasever=4.4 )` | | `RPM-GPG-KEY-qubes-4.4-primary` (correct) |

Why it matters: the first row is the call `qubes-dist-upgrade` makes in STAGE 2 of an in-place release upgrade
(QubesOS/qubes-dist-upgrade `scripts/qubes-dist-upgrade-r4.3.sh` on main `2e507773`, lines 377-379:
`rpm --import .../RPM-GPG-KEY-qubes-4.3-primary`, then
`qubes-dom0-update $dnf_opts --action=update --releasever=4.3 qubes-release`). Every dom0 repository names its key as
`RPM-GPG-KEY-qubes-$releasever-primary` (QubesOS/qubes-qubes-release `qubes-dom0.repo.in` on main `f5da609b`), and dom0's dnf resolves
`$releasever` to the running release unless `--releasever` is passed. Today that call works, because
qubes-receive-updates checks against dom0's RPM database, where the upgrade script has just imported the next release's
key. With the revision the next release's `qubes-release` would be refused, and the upgrade would stop at STAGE 2 once
this code is in the dom0 that runs the upgrade. That means the next upgrade from main, or the R4.3 to R4.4 upgrade if
the change is backported to release4.3. The revision's tests did not cover a release-upgrade, `--repo` or `--setopt`
call, and the planned body says the export "resolves `$releasever` and the repository options", which is not true for
options the caller passes.

Evidence tier: a container check, not a live dom0 run. It runs the revision's own option-parsing loop and
`export_repo_keys()` (extracted from `bd41250:dom0-updates/qubes-dom0-update`, sha256 `344a2988...`) in a Fedora 41
container with `dnf5-<public-ip>`, the same dnf5 as R4.3.2 dom0, on the build host (`qubes-lab-aws2`, boot_id
`03c1f25f-f96a-42fc-a8fb-568056a3ad7b`). That a package whose key is missing from `keyring.asc` is refused
(`digests SIGNATURES NOT OK`) is already shown live by R1's own S2/S4 runs.

Logs and scripts: `aws:/srv/qubes-lab/runs/completion-20261212/JQ-R1/evidence/` (`judge-checks-releasever.log`,
`judge-checks-repo-opts.log`, `judge-checks-dbpath.log`, and the `check-*.sh` / `run-*.sh` that produced them).

## Checked and fine

- Thread, re-read live at 2026-12-14 ~04:05Z: #254 open, not draft, head `fd8c3383`, base `f2120f69`, mergeable. The only
  comments are codecov and marmarek's design request (2026-12-12T17:53:53Z). No reviews, no inline comments, and the
  timeline holds only our own cross-references. marmarek has not changed course. Upstream `main` is still `f2120f69`.
- Issue: QubesOS/qubes-issues#11404 is our report. It is open and unassigned, has no comments, and no PR by anyone else
  is linked. andrewdavidwong labelled it `security`, `needs diagnosis`, `affects-4.3` and `C: installer` on 13 Dec, and
  `P: default` stayed. The installer side is in our qubes-anaconda#42 and qubes-qubes-release#38 (both open).
- Pacing: this revises our reviewed PR, which ben asks us to do before opening new ones. We have 5 open PRs in this repo
  (#250, #251, #253, #254, #255). Nobody has labelled any of them low priority.
- Matrix inbox (`matrix-inbox.jsonl`, 17 messages, newest 2026-12-14 04:13 UTC): the only messages from an
  `:invisiblethingslab.com` account are two from ben on 12 Dec (15:29Z and 17:58Z), before the 2026-12-13 00:25Z cutoff.
  marmarek has not answered in the room, and nothing asks to stop or slow down.
- Receive side: `rpmkeys -K --dbpath DIR` trusts only the keys in DIR on rpm-4.20.1 (Fedora 41) and rpm-6.0.2
  (Fedora 44). An empty DIR or the wrong key gives `SIGNATURES NOT OK`. The right key, also when it is concatenated with
  another key in one `.asc`, gives `digests signatures OK` (`judge-checks-dbpath.log`). So the qubes-receive-updates
  half is sound and still works if dom0 moves to rpm 6.
- The commit is as the manifest says: the bundle and the patch match, tree `b2de4baf`, author and committer
  `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, on `f2120f69`.
- The proof at `64a5a151` supports every scenario it lists. The planned body has a short visible part (3.2 KB), 4
  balanced folds, `Related to QubesOS/qubes-issues#11404` and `Written with AI assistance.` last, and no lab names or
  model names.

## What would unblock it

1. A rework lane makes one considered revision of `bd41250` (rule 7e):
   - The key export must see the same repository options as the UpdateVM's dnf. At least `--releasever=*`, `--repo=*`,
     `--repoid=*` and `--setopt=*` must reach it, or a general rule for dnf options that pick repositories, keys or the
     release. Those options must also stay in `YUM_OPTS`, `UPDATEVM_OPTS` and `QVMTEMPLATE_OPTS` as today. Check that
     `dnf --dump-repo-config` accepts whatever is passed.
   - Re-run `evidence/check-releasever.sh`, `check-repo-opts.sh` and R1's `build/test-export-repo-keys.sh` against the new
     commit. In every case the keyring must match the repositories the UpdateVM's dnf enables.
   - Live, in a nested 4.3.2 lab: do a release change the way `qubes-dist-upgrade` does it. Put the other release's key
     file in `/etc/pki/rpm-gpg`, `rpm --import` it, run `qubes-dom0-update --action=update --releasever=<other> <pkg>`,
     and have the UpdateVM send a package signed with that release's key. Stock must accept it, `bd41250` must refuse it
     and the reworked commit must accept it. Keep the existing S1-S6 and normal-use runs.
   - Optional, from reading the code only and not tested: `keyring.asc` is created with the caller's umask, while
     qubes-receive-updates opens it as the dom0 user (uid 1000 in the traces). With a `077` umask, `os.open` raises
     `PermissionError`, which is not caught. An explicit mode (0644) avoids that. The lock-file code nearby also sets its
     group and mode explicitly.
   - Texts: fix the "resolves `$releasever` and the repository options" sentence in pr-body.md and reply-254.md, and add
     the release-change run to the tested list and the folds.
2. A new judge item, then the push as in push.md. The `--force-with-lease` expectation `fd8c3383` holds as long as
   nobody pushes to the branch.

## Priority and title for the next judge

- `[sec:mid]`, raised from the lock-only commit's `[bug:low]`. R1's live run shows that main accepts a devel-signed
  package from a compromised UpdateVM and dnf takes it as an upgrade, while the revision refuses it. That is a security
  effect under the Qubes threat model, where the UpdateVM is untrusted. It is the same class as QubesOS/qubes-issues#8632
  ("R4.2-rc1 dom0 trusts too many keys for RPM package signing", `P: major`, `security`). It is not high, because the
  UpdateVM can only choose among builds that Qubes signed, and the installer's key import is handled separately. That
  matches the triage of #11404 (`security`, `P: default`).
- Title: keep the repo's `<component>: summary` style and match the commit subject, for example
  `dom0-updates: verify packages with the enabled repos' keys only [sec:mid]`. The planned title ends in "..., during an
  update", which reads awkwardly.
- Keep `Related to QubesOS/qubes-issues#11404`, not `Fixes`: the change doesn't stop the installer from importing the
  keys. No other open issue is resolved by it.
- release4.3: don't open a backport PR. Offer it in the reply instead (it needs a manual merge), as maintainers
  cherry-pick. The `--releasever` fix matters most there, since R4.3 dom0 runs the R4.3 to R4.4 upgrade.

## Reply

Not posted. Nothing on #254 is waiting for an answer from us except the revision itself, so a "still working on it"
comment would only be noise.

## Superseded (judge JQ-R1-254-REWORK, 2026-12-14 06:41 UTC)

Not to be pushed: R1-254-keyring-revision-v2 replaced this draft. #254 is at signed 07d3c732 (tree 50ac86da, the reworked commit cda98ad), see done/R1-254-keyring-revision-v2.md. A push of this item would fail its lease anyway (it expects fd8c3383).
