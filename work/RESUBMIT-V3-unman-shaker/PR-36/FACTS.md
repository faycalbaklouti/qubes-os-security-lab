# Facts for the description of unman/shaker#36

Written by Claude Opus 5.5 on 16 Dec 2026 from the final diff (one commit, unchanged since 12 Dec), the proof page
and its logs, and the repository at `main` 963a992. Nobody has commented on or reviewed the PR.

PR title (unchanged): `git: serve only the repository named in the qrexec call [sec:mid]`

Proof page (all logs, commands and screenshots): PROOF_URL. Its tables are named A (per-repository rule),
B (default `ask` rule), C (normal use).

Placement: V = visible description, T = the bold "Testing and verification" fold, F = the plain fold with the
decisive lines below it, P = proof page only (leave out of the text).

## Security grounds (V, first lines; the PR is tagged `sec`)

- Attacker: a compromised qube that dom0 policy allows to use one repository in sys-git. It controls what it writes
  to the git service on stdin.
- What it crosses: the policy's grant for one named repository. The other repositories in sys-git belong to other
  qubes. The README says of its per-repository rules: "These rules will allow QUBE to access the REPO repository on
  sys-git, but no other."
- Precondition: sys-git set up with this formula (opt-in), under either rule the formula documents: the
  per-repository rules in `git/README.md`, or the default rule `qubes.Git * @anyvm @anyvm ask` that `git/create.sls`
  writes. Under the default rule, the dom0 prompt names the repository the client put in the call, and the user
  decides on that name.
- What was shown, on Qubes OS 4.3.2: a client allowed only `qubes.Git+public` read a file from another repository,
  `secret`, and replaced the history of `secret` with a force-push. Under the default rule, the dom0 prompt read
  `qubes.Git+public`, and allowing it served `secret`. With this commit all of these are refused.

## Cause and change (V)

- Cause: `git-qrexec` names the repository twice: in the qrexec call (`qubes.Git+REPO`), which dom0 policy checks and
  the prompt shows, and on the service's stdin. `qubes.Git` serves the name from stdin and never reads
  `QREXEC_SERVICE_ARGUMENT`.
- Change: `qubes.Git` exits when the name on stdin differs from `QREXEC_SERVICE_ARGUMENT`. The check sits after the
  two existing format checks and uses their `|| exit 1` style.
- Why this way (one clause at most): it refuses a mismatch instead of serving some other repository. The shipped
  `git-qrexec` already sends the same name in both places, so clients don't change and normal clones and pushes work
  as before.
- Behaviour change beyond the fix (V, one clause): a `qubes.Git` call without an argument is now refused. The shipped
  `git-qrexec` has sent one since unman's commit f67aea1 (Nov 2022), so only a client older than that is affected.
- Upgrade (V, one sentence, or leave out if the text reads better without it): an existing sys-git keeps the old
  service after a package update until `qubesctl --skip-dom0 --targets=sys-git state.apply git.install` runs again,
  because `git.spec` applies `git.install` only on first install.

## Commit message (the text may reuse it; it is unchanged)

```
git: serve only the repository named in the qrexec call

git-qrexec calls qubes.Git+REPO so that dom0 policy can limit a qube to
one repository, as the README describes. qubes.Git ignores that argument
and serves whatever repository name the client writes on stdin. A qube
allowed only qubes.Git+REPO can therefore clone or push any repository
in sys-git.

Refuse the request when the name on stdin differs from
QREXEC_SERVICE_ARGUMENT. The shipped git-qrexec already sends the same
name in both places, so normal use does not change.
```

## Testing and verification (T, three to five plain sentences)

- Where: Qubes OS 4.3.2 (qubes-core-qrexec 4.3.15). A sys-git qube and a client qube on debian-13-xfce, the
  formula's template, set up with the formula's `git.install` and `git.install_client` states (`qubesctl`), once from
  `main`, once from this commit and once with this commit reverted. The client was allowed only `qubes.Git+public`
  with the README's per-repository rule.
- Before and after: on `main` and with the revert, the client read `key.txt` from `secret`, and its force-push
  replaced the history of `secret`. With this commit both were refused and `secret` kept its first commit
  (tables A2, A3).
- Default rule: on bare-metal Qubes OS 4.3.2, with the formula's default `ask` rule, the real dom0 prompt read
  `qubes.Git+public`. Allowing it served `secret` on `main` and with the revert, and nothing with this commit
  (table B).
- Normal use, on all three: clone, commit, push and pull of `public` with the shipped `git-qrexec`; a direct
  `qubes.Git+secret` call refused by policy; the README's any-repository rule still clones `secret` (tables C1-C4).
- Not tested: `git.create` itself (its qube prefs were given to the test qubes) and the `3isec-qubes-git` package's
  `%post`.
- Proof link: PROOF_URL

## Decisive lines (F, below the testing fold: one plain fold per run, "Before: main" and "After: this commit")

Split into the two folds on 16 Dec after the plan round of #37 in this repository (one fold per run, D2.6). Qube
names in the logs are replaced by their roles, `sys-git` and `client`, and the commands are shortened; the full
commands and output are on the proof page. `evil-qrexec` is the shipped `git-qrexec` with `secret` on stdin
and `qubes.Git+public` in the qrexec call.

```
# main
client$ git clone -q ext::evil-qrexec stolen; cat stolen/key.txt
TOKEN=only-for-trusted-qubes
client$ git push -q --force ext::evil-qrexec master:master
sys-git$ git -C ~/repos/secret log --oneline master
304d882 overwritten by client

# this commit
client$ git clone -q ext::evil-qrexec stolen; cat stolen/key.txt
cat: stolen/key.txt: No such file or directory
client$ git push -q --force ext::evil-qrexec master:master
sys-git$ git -C ~/repos/secret log --oneline master
02f14b8 secret initial
```

A shorter reproducer, if the text wants one example in the visible part instead (V or F, not both): from a qube
allowed only `qubes.Git+public`,
`printf 'git-upload-pack 3 secret\n0000' | qrexec-client-vm sys-git qubes.Git+public | head -c 200`
prints the ref advertisement of `secret` on `main` (`0105ded496de... HEAD`) and nothing with this commit (table A1).

## Leave out (P or nowhere)

- How the bug was found, and the history of the PR (first posted on 12 Dec with a test on Fedora 44 qubes).
- Host details of the test systems, the screensaver on the bare-metal system, earlier tries of the prompt helper.
- The installed file hashes (`b9dc3002...` for this commit, `c00fa0b9...` for `main` and the revert): on the proof
  page.
- A Fedora client hangs for an unrelated reason (a separate PR, unman/shaker#38).
- No issue exists, so there is no `Fixes` line.
- Don't write the AI disclosure sentence: it is added after the text.
