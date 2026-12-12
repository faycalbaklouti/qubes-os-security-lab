# unman/shaker qubes-doc / qubes-builder: expired GitHub CLI key, end-to-end test

Result: applying the formulas' install state with main fails at `gh` with `Transaction failed: Signature verification failed` and installs nothing from that step. With the patch the state installs `gh` 2.107.0 (`gh --version` runs) and imports the new key `7F38BBB59D064DBCB3D84D725612B36462313325`.

## Environment

| | |
|---|---|
| Host | bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 qubes-core-dom0 4.3.53-1.fc41, qubes-mgmt-salt-dom0 4.2.4-1.fc41 (Xen dom0, no KSM) |
| Qube | throwaway AppVM `e2e-k1b-gh` on `fedora-44-xfce` (Fedora 44, dnf5 5.4.9, rpm 6.0.2); the formulas target Fedora 43, which was not tested |
| Network | the bare-metal host's qubes have no NetVM. The qube reached the internet through a SOCKS proxy: an ssh reverse forward on dom0's `127.0.0.1:18080`, reached from the qube with the same socat line `qvm-connect-tcp 18080:dom0:18080` runs (`qubes.ConnectTCP`, temporary policy file), and `proxy=socks5h://127.0.0.1:18080` in the qube's `dnf.conf`. This stands in for the template's update proxy. |
| Upstream | `https://github.com/unman/shaker` main `963a992539822518245dfb40533f909e33cac51e`; patched = that + `patch/0001-qubes-builder-qubes-doc-update-GitHub-CLI-signing-ke.patch` |
| Key files | main `gh.asc` sha256 `ccae5365d2f4c335dcdf6d39e72ca8910c371e6f26b54614ff165588a9fdc1a1` (only `2C6106201985B60E6C7AC87323F3D4EA75716059`, expired 2026-09-05). Patched `gh.asc` sha256 `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd`, byte-identical to https://cli.github.com/packages/githubcli-archive-keyring.asc fetched 12 Dec 2026; holds the old key and `7F38BBB59D064DBCB3D84D725612B36462313325` (created 2026-04-07). |
| Date | 12 Dec 2026, 10:38-10:50 UTC |

## How it was run

Script `logs/run.sh` (`setup`, `dnf stock|patched`, `state stock|patched`, `cleanup`). Before each step the qube's `gh`, GitHub keys and repo files are removed.

1. `dnf`: the formula's two files are put where the state puts them (`/etc/yum.repos.d/gh-cli.repo`, `/etc/pki/rpm-gpg/gh.asc`), then the state's `rpm --import /etc/pki/rpm-gpg/gh.asc` and `dnf -y install gh`.
2. `state`: the formula's `qubes-doc/` files (`install.sls`, `gh.asc`, `gh-cli.repo`) from main, then from the patched tree, are copied to dom0's `/srv/salt/qubes-doc/` and applied with `qubesctl --skip-dom0 --show-output --targets=e2e-k1b-gh state.apply qubes-doc.install`.

## Result

| Step | main | patched |
|---|---|---|
| `rpm --import gh.asc` | exit 0, warns the certificate is expired and has no usable signing key | exit 0, same warning for the old key, new key imported |
| `dnf install gh` (`logs/dnf-*.log`) | `Transaction failed: Signature verification failed.` ... `Import of the key didn't help, wrong key?`, `gh` not installed | `Complete!`, `gh version 2.107.0 (2026-12-10)` |
| `state.apply qubes-doc.install` (`logs/state-*-full.out`) | file and import states OK; `pkg.installed` fails with the same signature error; nothing from the package list installed | `gh`, `podman`, `ruby` installed; `pkg.installed` still reports `nodejs` as failed (the `nodejs22-*` packages were installed; Fedora 44 naming) |

The first patched `state.apply` attempt was cut off because qubesd on the host was restarted by another test (`logs/state-patched-attempt1-qubesd-down.log`); it was re-run with qubesd up (`logs/state-patched.log`).

## Second, independent run (both formulas)

A second run on the same host (10:04-10:10 UTC, throwaway qube `e2e-k1b2-ghtpl` on `fedora-44-xfce`, its own proxy, script `logs/gh-bare-metal host-run.sh`) applied both `qubes-doc.install` and `qubes-builder.install`, main and patched: `logs/state-qubes-doc-{stock,patched}.log`, `logs/state-qubes-builder-{stock,patched}.log`. Same result: main fails at `gh` with the signature error, the patch installs `gh` 2.107.0. On Fedora 44, `qubes-builder.install` still reports `pacman-key` as failed after the patch, unrelated to the key.

Not covered: Fedora 43 templates (what the formulas create), and the formulas' `create`/`clone` states that make the real `template-qubes-doc` and `template-qubes-builder` templates. The throwaway qube, the policy file and `/srv/salt/qubes-doc` were removed after the run.
