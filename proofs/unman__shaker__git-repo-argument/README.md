# unman/shaker#36, first record (12 Dec): a client allowed one sys-git repository can read and overwrite the others

A compromised client qube that dom0 policy allows to use only one repository in the git server qube can read and force-push any other repository there. It only has to name the other repository on stdin: on `main` (`963a992`), `qubes.Git` serves that name and never compares it with the repository that policy allowed. This run showed it on Qubes OS 4.3.2 with the policy from `git/README.md`: a client restricted to `qubes.Git+public` cloned `secret`, read its `TOKEN=only-for-trusted-qubes`, and overwrote its history.

The 3-line patch in `git/qubes.Git` requires the repository name on stdin to match `QREXEC_SERVICE_ARGUMENT`. That blocks the cross-repository access, and normal clone, fetch/pull and push keep working.

[unman/shaker#36](https://github.com/unman/shaker/pull/36) is open on 18 December 2026. Its description links a later record, [the run on Debian](../unman__shaker__git-repo-argument-debian/README.md), which repeats this test on the formula's own template and also covers the formula's default `ask` rule. The patched `qubes.Git` installed here has the same SHA-256 (`b9dc3002...`) as the file of the PR head `45a0870` in that record.

## Result

| Client action | Stock `main` | Patched |
|---|---|---|
| 1. clone, commit, push `public` | succeeds | succeeds |
| 2. pull into a new repository | succeeds | succeeds |
| 3. clone `secret` directly | refused | refused |
| 4. ask `+public` for `secret` | leaks refs | empty output |
| 5. clone `secret` via `+public` | succeeds | refused |
| 6. force-push via `+public` | overwrites `secret` | refused |

Details from `logs/test-stock.log` (stock) and `logs/test-patched.log` (patched):

1. Clone, commit and push `public` via `git-qrexec`: both succeed (`aee3847 client stock`, `f2ba5e3 client patched`).
2. `git init` + remote + `git pull sg master` on `public`: both succeed.
3. Clone `secret` directly via `git-qrexec` (`qubes.Git+secret`): `Request refused` by dom0 policy on both.
4. Ask `qubes.Git+public` for `secret` with the command below. On stock the output starts with the `secret` ref advertisement (`010b953d56b0... HEAD ...`). Patched, the output is empty (`qubes.Git` exits 1).
5. Clone `secret` through `qubes.Git+public` (`ext::evil-qrexec`): on stock it succeeds and reads `TOKEN=only-for-trusted-qubes`. Patched, it is refused and no clone is created.
6. Force-push to `secret` through `qubes.Git+public`: on stock it overwrites `secret` (`98e2286 overwritten by client`). Patched, it is refused and `secret` stays at `6647d8c secret initial`.

Row 4 ran this command in the client:

```text
printf 'git-upload-pack 3 secret\n0000' | qrexec-client-vm e2e-k1b-git qubes.Git+public | head -c 200
```

## How it was run

Scripts: `logs/run.sh` and `logs/all.sh`. In commands, policy and logs, the server name ends in `-git` and the client name in `-gitc`.

1. Placed `git/` from `main` (and then from the patched tree) at `/srv/salt/git` in dom0 and applied the real Salt states:
   ```sh
   qubesctl --skip-dom0 --show-output --targets=e2e-k1b-git state.apply git.install
   qubesctl --skip-dom0 --show-output --targets=e2e-k1b-gitc state.apply git.install_client
   ```
   (`logs/apply-stock.log`, `logs/apply-patched.log`). `git.create` was not used because it requires `debian-13-xfce`, which is not installed on this bare-metal host.
2. Initialized two bare repositories in the server qube, `/home/user/repos/public` and `/home/user/repos/secret`. The second holds `key.txt` with `TOKEN=only-for-trusted-qubes` (`logs/repos.log`, `logs/repos-patched.log`).
3. Configured a policy file in `/etc/qubes/policy.d/`, following `git/README.md` and scoped to the test pair:
   ```text
   qubes.Git  +public  e2e-k1b-gitc  @anyvm  allow target=e2e-k1b-git
   qubes.Git  *        e2e-k1b-gitc  @anyvm  deny
   ```
4. Ran the normal-use operations: `git clone`, commit, `git push`, and `git init` + `git pull` via `git-qrexec`, plus a direct `qubes.Git+secret` call, which policy denies. Then ran three bypass checks: the `qrexec-client-vm` call above, a full `git clone` of `secret` via `qubes.Git+public`, and a `git push --force` into `secret` via `qubes.Git+public`.

## Environment

- Host: bare-metal Qubes OS 4.3.2, Xen `4.19.6-7.fc41`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`. KSM and Xen page sharing were off (`sharing_used_memory: 0`); no result here depends on timing or memory.
- dom0 packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, `qubes-mgmt-salt-dom0-4.2.4-1.fc41.noarch`, `salt-3007.15-2.fc41.noarch`.
- Test qubes: two throwaway AppVMs on `fedora-44-xfce` (`netvm=''`), a server and a client, with `git-core-2.56.1-1.fc44.x86_64`. The client's `/bin/sh` pointed at `dash-0.5.13.6-1.fc44.x86_64`.
- Upstream base: `https://github.com/unman/shaker` `main` `963a992539822518245dfb40533f909e33cac51e`.
- Patch: the kit file `patch/0001-git-serve-only-the-repository-named-in-the-qrexec-ca.patch`, which this folder doesn't hold.

SHA-256 of the installed `/etc/qubes-rpc/qubes.Git`:

- stock: `c00fa0b94f9f182c32d594a07a7b06417b27525fd5d8d13e2af6b8bf9a223e05`
- patched: `b9dc300209d6e754643fe4ce7357ab51a95767cf8d004b9d3fd6c24ee075c543`

## What was not covered

- Running `git.create` against a `debian-13-xfce` template (not installed on the bare-metal host), and clicking an interactive `ask` dialog. The later record linked above covers both.
- Note on the client's `/bin/sh`: on Fedora 44 (`/bin/sh` -> GNU bash 5.3.9), the background logging pipeline `( echo $GIT_EXT_SERVICE $2 $3; exec cat) | tee -a /home/user/log > /home/user/log2 &` in `git-qrexec` competes for stdin with `qrexec-client-vm` and hangs `git clone` even on `main` (`logs/fedora-client-hang-trace.log`). Pointing `/bin/sh` to `dash` in the client AppVM matches Debian's `/bin/sh`, where `dash` redirects the stdin of a background job from `/dev/null`. This server patch doesn't fix the client issue. [unman/shaker#38](https://github.com/unman/shaker/pull/38) fixes it ([its record](../unman__shaker__git-qrexec-stdin/README.md)).
- All throwaway qubes, `/srv/salt/git` and the temporary policy file were removed after the test.

Models used: finding, patch and the runs of 12 Dec by models the records don't name, reviews on 12 Dec by Claude Fable 5.2 and Gemini 4 Carbon (advisory 56), page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
