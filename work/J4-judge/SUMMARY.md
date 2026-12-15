# J4: judge pass on K2's two side findings (nothing posted)

Both findings are real and not reported upstream. Verdicts:

| Finding | Verdict | Title tag | Evidence |
|---|---|---|---|
| split-ssh on a Fedora vault ignores `.ssh-add-option` when the service loads the keys | SEND issue + PR | none | Live on bare-metal Qubes OS 4.3.2 with the shipped 1.1.0 package, before and after a one-line fix built as an RPM |
| `qvm-convert-pdf --password` needs `qpdf`, which nothing installs | SEND issue only | `[low priority]` | Live with the shipped 2.2.1 package (failure); the "works with qpdf" half rests on K2's log until my queued run finishes |

## 1. split-ssh: key options are dropped at boot (Fedora, SELinux enforcing)

What a user sees: a key they limited with `-t` (lifetime), `-h` (hosts) or `-c` (confirm each use) is loaded without that limit every time the vault boots. A client qube that is allowed to use the agent then signs with it freely. `split-ssh list` shows no difference. `split-ssh reload <agent>` fixes it until the next boot.

Reproduced with the shipped `qubes-split-ssh-1.1.0-1.fc44` (r4.3 `current`, signature checked) in a clone of `fedora-44-xfce`, `getenforce` = Enforcing, `selinux-policy-targeted-44.13-1.fc44`. From a second qube, through `qubes.SshAgent+work`, after a vault boot:

| Option file | Shipped 1.1.0 | After `split-ssh reload` | Main + fix (RPM), after boot |
|---|---|---|---|
| `-c` | signed, no confirmation | refused | refused |
| `-t 30` | signed 45 s after start | key gone | signs at 10 s, gone at 50 s |
| `-h github.com` | signed arbitrary data | refused | refused |
| none | signs | signs | signs |

Root cause: `/usr/lib/split-ssh/start-agent` is labelled `lib_t`, so the script runs as `init_t`. Its `[ -r "${key}.ssh-add-option" ]` test is denied on `ssh_home_t` files (three `avc: denied { read }` per boot), so the options are skipped. `grep`, `cat` and `runuser` run as `unconfined_service_t`, so the keys still load. `setenforce 0` makes the options work. A service restart brings the bug back. The package ships no SELinux policy.

Fix tested: drop the `-r` test and use `opts=$(cat -- "${key}.ssh-add-option" 2>/dev/null || true)`. Zero denials afterwards.

Judgement:
- Not a qube isolation break and not QSB material: the client is already allowed to use the key. It is a security restriction that silently fails open, in a setup the Ansible collection's README documents (`-t 1800 -h github.com -h gitlab.com`). That is why it gets no `[low priority]` tag.
- Affected: Fedora-based vaults with the opt-in package (not installed by default) and option files. Debian has no SELinux and is not affected; checked only in a Debian 13 container.
- Not known upstream: the repo has two merged PRs and no issues; qubes-issues has only #1962 and #11101 (unrelated).
- To state in the PR (already in the draft): with the fix a `-c` key loaded by the service is refused, never confirmed, because the service's agent has no display.

Before sending: publish `proof/`, fill `<PROOF_URL>`, `<ISSUE>`, `<PR_URL>`, sign the commit, and run the issue's six-line reproducer once verbatim (my run used the same sequence with three keys). Not run: a Debian-based vault on Qubes, `tests/splitssh`, the Ansible role itself (I wrote its boot snippet by hand), a second-model adversarial review.

## 2. pdf-converter: `--password` fails because `qpdf` is missing

Reproduced with the shipped `qubes-pdf-converter-2.2.1-1.fc44` in a clone of the default template: `error: locked.pdf: [Errno 2] No such file or directory: 'qpdf'`, 0/1, no trusted file, original untouched. A PDF without a password converts fine.

Facts:
- `Job._reencrypt()` runs `qpdf`; added by 7c071d0 (April 2026), first released in 2.1.26. Still on main 7ea66b6.
- No `qpdf` dependency in the spec, `debian/control`, the PKGBUILD, or in the published packages (Fedora 2.1.26, 2.2.1, 2.2.2; Debian 2.2.1 and 2.2.2). Unit tests mock the call.
- Default templates don't have `qpdf`: live for `fedora-44-xfce`; package metadata for Debian 13.
- Not known upstream (closest: #2380 from 2016).

Judgement: a plain functional bug with a one-package workaround, hence `[low priority]`. Issue only: the fix is three dependency lines, the Requires-or-Recommends choice belongs to the maintainer, and this account already opened #11393, #11394 and PR #67 on the same component today. A tested patch and RPM are in the lane directory if a PR is wanted later.

## Pending on the bare-metal host

Another lane restarted qubesd in the middle of my pdf after-run. The rest (shipped 2.2.1 plus `qpdf`, then an RPM with `Requires: qpdf`) and the removal of my three throwaway qubes now run from one detached job that waits for `/root/e2e/LOCK`. About 30 jobs were queued ahead of it at 10:42 UTC. Until it runs, `e2e-j4-tpl`, `e2e-j4-vault` and `e2e-j4-client` still exist (the client is running, 600 MB). The dom0 policy file I added is already removed.

Check: `ssh perf2bm 'cat /root/e2e/J4/DONE /root/e2e/J4/cleanup.log'`. If the job never got the lock: `/root/e2e/J4/cleanup.sh` inside the lock.

Seen on the way, not caused or touched by this lane: from 10:27 to 10:36 UTC qubesd hung at start because a qubesd restart had interrupted an lvm command and left `vm-pool-tpool` suspended. At 10:37 the device `qubes_dom0-vm--e2e--l7--winbuild--root` was still suspended.

## Files

`/srv/qubes-lab/runs/completion-20261212/J4-judge/`
- `verdicts.json`, `SUMMARY.md`
- `drafts/split-ssh-issue.md`, `drafts/split-ssh-pr.md`, `drafts/pdf-issue.md` (traces in `<details>`, placeholders `<PROOF_URL>`, `<ISSUE>`, `<PR_URL>`), `commit-msg-split-ssh.txt`
- `proof/`: run logs and the scripts that produced them
- `patch/`: both patches; `rpms/`: built RPMs; `shipped/`: the published RPMs used; `src/`, `fix/`: clones
