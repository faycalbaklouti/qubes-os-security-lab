# Judgement: QubesOS/qubes-core-admin-linux#254, item R1-254-keyring-revision-v2 (judge JQ-R1-254-REWORK)

Judged 2026-12-14 06:26-06:45 UTC on claude-opus-5-5, no subagents. Live PR read at ~06:30Z and again right before the
push (06:40Z): open, not draft, head `fd8c3383`, base `f2120f69` (= upstream main), two comments (codecov, marmarek
2026-12-12T17:53:53Z), no reviews, no inline threads, body never edited, timeline only our own tracker cross-references.

## Gate 1: the earlier hold's checks, in the proof (pass)

Checked in the raw logs of tracker `c3e94171` (published README byte-identical to the lane's copy):

| Hold asked for | Evidence | Result |
|---|---|---|
| key export sees `--releasever`, `--repo`, `--repoid`, `--setopt` (and the rest) | helper allow-list; `logs/updatevm-equivalence.log` 15 of 15 command lines match the UpdateVM's own dnf on Fedora 41 and 44 (draft: MISMATCH on the STAGE 2, `--repo`, `--repoid`, `--setopt`, `--setvar`, `-- --releasever` lines) | pass |
| options stay in `YUM_OPTS`/`UPDATEVM_OPTS`/`QVMTEMPLATE_OPTS` as today | diff: qubes-dom0-update's option loop is main's; only 12 added lines | pass |
| `dnf --dump-repo-config` accepts what is passed | `logs/dnf-dump-probe.log`: rc=2 `Unknown argument "--allowerasing"` without a command, the command runs with one; helper passes only global repo options | pass |
| live release change like qubes-dist-upgrade STAGE 2 | J1: stock accept, draft refuse, commit accept (keyring `93717b0f` `e99d6ad1`), main-again accept, draft-again refuse | pass |
| keep S1-S6 and normal use | commit: S1 refused, S2 `digests SIGNATURES NOT OK`, S3 1 transfer + 3 `Another update transfer is in progress`, S4 refused/accepted with `--enablerepo`, S6 exit 1 keyring gone; R1-R4 real download same as main, keyring gone after each run, `--check-only` creates none | pass |
| optional umask point | U: draft mode 600 `PermissionError`; commit mode 644, accepted | pass |
| texts: drop "resolves `$releasever` and the repository options" | not in pr-body.md or reply-254.md; body now says which options and why | pass |

Revert arms: main-again accepts everything again (S1, S2 with dnf "Upgrading: qubes-rpm-oxide 0.2.9-1.1", key
`1cbe626c`), draft-again refuses J1-J4 and U again. The draft-again arm stopped before S6 and its closing S1 (UpdateVM
stopped answering qrexec); both ran on the draft's first arm and on this commit, so nothing about the commit is missing.
One dangling reference: the proof README cites `logs/versions.txt`, which isn't in the published folder; the same
versions are in the README and in each log's environment block, so no claim lacks evidence (noted, not fixed: the
tracker permalink is pinned in the body).

## Gate 2: maintainer-view review of the whole change (pass)

- Follows marmarek's three steps exactly (export keyring, verify/refuse/lock in qubes-receive-updates, remove after
  receiving) and extends step 1 to every option that changes repositories, release or variables, for the reason the
  hold found (qubes-dist-upgrade's `--releasever`). The whole option list can't be used (dnf5 probe).
- Fits the repo: helper next to qubes-check-reboot-required in `dom0-updates/`, installed to `/usr/lib/qubes`, its
  pytest in `vmupdate/tests` like `test_check_reboot_required.py` (same fixture style), so CI's lint/mypy/tests cover
  it. `dom0-update:` is the prefix marmarek's own commits use. No Makefile lists these scripts; the spec is the only
  install list.
- dom0 side: `--setopt=reposdir=/etc/yum.repos.d` is required because dom0's dnf5 reads `/etc/yum.real.repos.d`
  (`20-qubes-dom0.conf`); `qubes-cached.repo` lives there, so it is correctly excluded. The EXIT trap is the script's
  only trap; the keyring is created only for runs that receive packages; `flock keyring rm keyring` after the
  existing `pidof` wait closes the window; the audio-switch recursion (bypasses the run lock) runs after the parent's
  removal, so it doesn't interfere. `/var/lib/qubes/updates` is `0770 root:qubes`, so the `--gui` non-root path still
  works.
- Receive side: open + `LOCK_EX|LOCK_NB` + `st_nlink == 0` check is race-free against the remover; keys imported into
  a temporary rpmdb; refusals print plain errors. Imports by path rather than from the locked fd: harmless, the
  directory is dom0-trusted and an early removal only fails closed.
- 4.3 updater GUI really runs `sudo qubes-dom0-update --refresh --check-only` then `-y`
  (qubes-desktop-linux-manager release4.3 `qui/updater/progress_page.py` lines 183, 192), which R1 reproduced.
- Overlap with open PRs: #90 (2022, option parsing in qubes-dom0-update) and #236/#242/#228 (spec); checked with
  `git merge-tree` before the push (see the overlap section below).

## Gate 3: clarity (changed, three edits)

What a maintainer needs first: that this is his design, what the attacker can do on main, and that the dist-upgrade
case works. The visible part does that in ~22 lines with one main-vs-PR table and the decisive verbatim refusals.
Four folds, one per run that matters (this PR, main, normal use, tests). Edits applied to `pr-body-judged.md`:

1. "Not run" now names "an UpdateVM with dnf4 instead of dnf5": the proof lists it, the body had dropped it, and
   Debian/Whonix UpdateVMs are a common setup a maintainer will ask about.
2. main fold: one line explaining the `main-again` label (main reinstalled after this PR's runs, same boot).
3. tests fold: one line saying `rework` is this PR and `bd41250` an earlier unpushed version kept as a control.

Reply and title left as planned: the reply leads with the answer, is two short paragraphs, offers the release4.3
backport, AI line last; the title matches the commit subject and the repo's prefix.

## Gate 4: security grounds and priority (pass, `[sec:mid]` kept)

First paragraph names the attacker (compromised UpdateVM, untrusted in the Qubes threat model), what it controls (which
packages it sends, and when), the precondition (fresh R4.3 RPM database with devel and community templates keys,
QubesOS/qubes-issues#11404), what was shown (main accepts a devel-signed build during an update and dnf lists it as an
upgrade) and the limit (only packages signed with keys dom0 already has). mid, not high: bounded to already-signed
builds; not low: dom0 package-trust boundary, same class as QubesOS/qubes-issues#8632 (P: major).

## Overlap with open PRs (no new conflicts)

`git apply --check` of each open PR's diff on main and on this commit: #90, #228 and #236 already fail on main (stale against main, not because of this change); #242 applies on both. Nothing to name in the body.

## Gate 5: duplicates, steer, pacing (pass)

No earlier reply, push or edit on #254 after it was opened (thread + ACTIONS.md). Matrix inbox: ITL messages only from
ben on 12 Dec, before the 2026-12-13T00:25Z cutoff; nothing asks to stop or slow down. Revision of a reviewed PR and a
security fix, which ben asked to prioritise; marmarek's review is 37 h old (rule 7e met).
