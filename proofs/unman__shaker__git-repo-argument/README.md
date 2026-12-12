# unman/shaker `sys-git`: per-repository qrexec policy, end-to-end test

On `main` (`963a992`), a client qube that dom0 policy restricts to `qubes.Git+public` can read and force-push any other repository in the git server qube by naming a different repository on stdin. With the 3-line patch in `git/qubes.Git`, `qubes.Git` requires the repository name on stdin to match `QREXEC_SERVICE_ARGUMENT`, blocking cross-repository access while normal clone, fetch/pull, and push continue to work.

## Environment

| Component | Version / Details |
|---|---|
| Host | Bare-metal Qubes OS 4.3.2, Xen `4.19.6-7.fc41`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64` (KSM / Xen page sharing: off, `sharing_used_memory: 0`) |
| dom0 packages | `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, `qubes-mgmt-salt-dom0-4.2.4-1.fc41.noarch`, `salt-3007.15-2.fc41.noarch` |
| Test qubes | Two throwaway AppVMs on `fedora-44-xfce` (`netvm=''`): `e2e-k1b-git` (server) and `e2e-k1b-gitc` (client, `/bin/sh` pointed at `dash-0.5.13.6-1.fc44.x86_64`), `git-core-2.56.1-1.fc44.x86_64` |
| Upstream base | `https://github.com/unman/shaker` `main` `963a992539822518245dfb40533f909e33cac51e` |
| Patch | `patch/0001-git-serve-only-the-repository-named-in-the-qrexec-ca.patch` |
| Installed `/etc/qubes-rpc/qubes.Git` SHA-256 | Stock: `c00fa0b94f9f182c32d594a07a7b06417b27525fd5d8d13e2af6b8bf9a223e05`; Patched: `b9dc300209d6e754643fe4ce7357ab51a95767cf8d004b9d3fd6c24ee075c543` |

## How it was run

Scripts: `logs/run.sh` and `logs/all.sh`.

1. Placed `git/` from `main` (and then from the patched tree) at `/srv/salt/git` in dom0 and applied the real Salt states:
   ```sh
   qubesctl --skip-dom0 --show-output --targets=e2e-k1b-git state.apply git.install
   qubesctl --skip-dom0 --show-output --targets=e2e-k1b-gitc state.apply git.install_client
   ```
   (`logs/apply-stock.log`, `logs/apply-patched.log`). `git.create` was not used because it requires `debian-13-xfce`, which is not installed on this bare-metal host.
2. Initialized two bare repositories `/home/user/repos/public` and `/home/user/repos/secret` (containing `key.txt` with `TOKEN=only-for-trusted-qubes`) on `e2e-k1b-git` (`logs/repos.log`, `logs/repos-patched.log`).
3. Configured `/etc/qubes/policy.d/29-e2e-k1b-git.policy` following `git/README.md`, scoped to the test pair:
   ```text
   qubes.Git  +public  e2e-k1b-gitc  @anyvm  allow target=e2e-k1b-git
   qubes.Git  *        e2e-k1b-gitc  @anyvm  deny
   ```
4. Ran normal-use operations (`git clone`, commit, `git push`, `git init` + `git pull` via `git-qrexec`, plus direct `qubes.Git+secret` denial check) and three bypass checks (`qrexec-client-vm e2e-k1b-git qubes.Git+public` with `git-upload-pack 3 secret` on stdin, full `git clone` of `secret` via `qubes.Git+public`, and `git push --force` into `secret` via `qubes.Git+public`).

## Before / After and Regression Results

| Client action | Stock `main` (`logs/test-stock.log`) | Patched (`logs/test-patched.log`) |
|---|---|---|
| Clone, commit, and push `public` via `git-qrexec` | succeeds (`aee3847 client stock`) | succeeds (`f2ba5e3 client patched`) |
| `git init` + remote + `git pull sg master` on `public` | succeeds | succeeds |
| Clone `secret` directly via `git-qrexec` (`qubes.Git+secret`) | `Request refused` (dom0 policy) | `Request refused` (dom0 policy) |
| `printf 'git-upload-pack 3 secret\n0000' \| qrexec-client-vm e2e-k1b-git qubes.Git+public \| head -c 200` | leaks `secret` ref advertisement (`010b953d56b0... HEAD ...`) | empty output (`qubes.Git` exits 1) |
| Clone `secret` through `qubes.Git+public` (`ext::evil-qrexec`) | succeeds, reads `TOKEN=only-for-trusted-qubes` | refused, no clone created |
| Force-push to `secret` through `qubes.Git+public` | overwrites `secret` (`98e2286 overwritten by client`) | refused, `secret` stays at `6647d8c secret initial` |

## What was not covered

- Running `git.create` against a `debian-13-xfce` template (not installed on the bare-metal host) and clicking an interactive `ask` dialog.
- Note on client `/bin/sh`: on Fedora 44 (`/bin/sh` -> GNU bash 5.3.9), the background logging pipeline `( echo $GIT_EXT_SERVICE $2 $3; exec cat) | tee -a /home/user/log > /home/user/log2 &` in `git-qrexec` competes for stdin with `qrexec-client-vm` and hangs `git clone` even on `main` (`logs/fedora-client-hang-trace.log`). Pointing `/bin/sh` to `dash` in the client AppVM matches Debian's `/bin/sh` (where `dash` redirects background job stdin from `/dev/null`). That separate client-script issue is untouched by this server patch.
- All throwaway qubes, `/srv/salt/git`, and the temporary policy file were removed after the test.
