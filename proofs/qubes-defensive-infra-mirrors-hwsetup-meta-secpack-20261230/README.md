# Defensive fixes for seven Qubes OS repositories

This directory has 46 commits for small bugs in seven repositories: 45 fixes and one test commit, one patch file per commit. Only qubes-infrastructure-mirrors has a test suite, so its tests are their own commit. For the other repositories the directory `harnesses/` has programs that run the real code with stand-ins for Salt, the rpm database, GPIO pins and similar services. For every repository the checks fail on the base commit and pass with the fixes. Nothing here has been sent upstream.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| qubes-infrastructure | `build2-vm.sls` and `logs-vm.sls` pin the GitHub RSA host key that GitHub revoked in March 2023 | Pin the key of `build-vm.sls` and remove the old one from known_hosts |
| qubes-infrastructure | Without a branch in the pillar, a builderv2 environment fetches the `master` branch of release-configs, which does not exist | Default to `main` |
| qubes-infrastructure | `webhooks.conf` has no `webhook_secret`, and rc.local copies `webhooks.service` from `/home/user` to `/etc/systemd/system` as root | Write the secret from the pillar when it is set, and copy the unit from a root-owned file |
| qubes-infrastructure | `builder-cleanup` exits when the log directory is missing, and takes a new builderv2 host for builderv1 | Create the directory, detect builderv2 by its checkout, create the lock |
| qubes-infrastructure | `trigger-iso-build.py` fails on a blank line of `builders.list` | Skip lines without three fields |
| qubes-infrastructure | `~/.ssh/config` is rewritten twice on every highstate and is executable by everybody, and `build-vm.sls` drops `ssh_port` | Keep the proxy settings in their own file, mode 0600, and write the port |
| qubes-infrastructure | `QUBES_GPG_AUTOACCEPT` is set in `~/.profile`, which a bash login shell skips when `~/.bash_profile` exists | Append it to `~/.bash_profile` too |
| qubes-infrastructure | The example pillar writes the builder config as lists of one-key items | Write mappings |
| qubes-infrastructure-mirrors | `mkmetalink` writes invalid XML for a mirror URL with `&`, and takes `<size>` from a different read than the hashes | Escape the values, read the file once, raise `ValueError` instead of `assert` |
| qubes-infrastructure-mirrors | The checker crashes on a redirect and on a partial mirror, and has no size or time limit | Write the redirect history as strings, catch the error where the checker is made, stop at 10 MB and 30 s |
| qubes-infrastructure-mirrors | `pyproject.toml` has a `[dependencies]` table that setuptools ignores | Use `[project]` with `requires-python` and `dependencies` |
| tests-hw-setup | `testbed_api.py` renders any `.jinja` file, escapes HTML in the kickstart, and puts any key line into it | Confine the path, render plain text, pass on only SSH public keys, with any comment that has no quote, backslash or control character |
| tests-hw-setup | `customboot-build` copies symlink targets from the PiKVM host into the boot disk, and writes an unquoted menu title | Refuse anything but files and directories, quote the title |
| tests-hw-setup | `connect-serial-console` runs the device name in a shell | Run picocom with an argument list |
| tests-hw-setup | `service-control` and `openqa-store-asset` use `$EUID`, `+=` and `$RANDOM`, which dash lacks | Use `id -u`, plain assignment and `/dev/urandom` |
| tests-hw-setup | `inject_ssh()` in rescue mode swaps the `cryptsetup` arguments, misspells a mount point and joins two commands | Fix the three commands |
| tests-hw-setup | `gadget-control` has no `import json`, `power-press` ignores `pulse_time`, can sleep for a negative time and ignores the expected LED state | Fix each of them |
| qubes-meta-packages | `%postun` retries `rpm -e` of a key for 15 minutes when the key is not in the database | Remove the key only while it is there |
| qubes-meta-packages | The VM packages never import their repository keys, the dom0 packages do | Import them in `%posttrans` |
| qubes-meta-packages | `package_qubes-vm-keys()` is never built and could not work, and `post_upgrade` fails on an existing `90-qubes-current.conf` | Build the package, and leave an existing file alone |
| qubes-mgmt-salt-base-overrides | `localemod.py` fails on Python 3 and splits a locale with a space into arguments. `qubessaltpatches` has a wrong `sys.modules` key, no `import sys` and uses `collections.Mapping` | Fix each, in a way that still works on Python 2 |
| qubes-libdnf | Patch 0006 leaks the rpmdb path and keeps a stale error when the fallback works | Clear both before the fallback |
| qubes-libdnf | Patch 0007 reads `ID` with the error of the missing `VERSION_ID` still set, so GLib logs two critical warnings | Keep that error apart, stop at an `ID` that cannot be unquoted, and give the error to the caller when the system is not Debian |
| qubes-secpack | `multisigntx-combine` uses the Python 2 `print` statement, and `proof_of_freshness.py` has no timeouts | Port it, add a timeout of 30 s |
| qubes-secpack | `keys/README.md` has an unclosed parenthesis and misses that the ITL templates use the QMSK-signed release key | Correct both |

## Left out on purpose

| Repository | Not changed | Why |
|---|---|---|
| qubes-infrastructure | `@anyvm` in the builderv1 policy for `qubesbuilder.AttachDisk` and `CopyTemplateBack` | That is the policy in the builder documentation. Both calls need a one-time key. A tag rule could not be tested for builderv1 disposables here. |
| qubes-infrastructure | `socat` package for `local.ConnectSSH` | `qubes-core-agent` requires `socat` already. |
| qubes-infrastructure | Duplicate nft rules when `rc.local` runs twice, TLS for the webhook | Needs a design decision. The secret is optional, so nothing is enforced without it. |
| tests-hw-setup | Removing the `/dev/gpiomem` link to `/dev/mem` in `leds.sls` | The link adds no access, `/dev/mem` has its own mode. `rpi_ws281x` in SPI mode maps physical addresses through it, so the LED strips would stop. |
| tests-hw-setup | A lock in `release()`, ipxe links for `custom` and `fallback`, `server.close_clients()`, stale socket and umask in `gadget-control` | The lock would deadlock with the openqa and gitlab claim code. The ipxe intent is unclear. Python removes a stale socket by itself, and a socket of mode 0755 gives no write access. |
| qubes-meta-packages | `centos` target of the VM spec | There are no CentOS repo or key files, so the build fails loudly and a fix would install the Fedora repository. |
| qubes-meta-packages | `repo_gpgcheck = 1` and `SigLevel = Required DatabaseRequired` | Server dependent. The signatures exist and verify with the packaged keys for the devel and contrib repositories (checked 30 Dec 2026), but dnf and pacman could not be run here, and a key rotation would then block updates. |
| qubes-libdnf | Patch 0012 with `/tmp/data` | A path in the build directory would end up in the test binaries and break reproducible builds. |
| qubes-librepo | Patch 0003 | `SET(CMAKE_SKIP_RPATH TRUE)` after `ADD_LIBRARY()` strips the RPATH, as `harnesses/cmake_skip_rpath.sh` shows. |
| qubes-secpack | `keys/doc-signing/unman-qubes-doc-signing-keys.asc` | The key expired on 30 June 2026. No key file is changed, because the maintainers sign this repository. They should refresh or retire it. |

## Things to know before sending

I did not look for open pull requests in these repositories, so overlaps with them are not checked.

Three changes alter behaviour on purpose. The VM packages import the repository keys at install time, as the dom0 packages do. Arch gets a new package, `qubes-vm-keys`. A pillar without `webhook_secret` keeps the old webhook behaviour, because the secret is optional.

qubes-libdnf, qubes-librepo and qubes-mgmt-salt-base-overrides are legacy repositories without a builderv2 file, so the maintainers may prefer not to take patches for them.

Nothing ran in a Qubes OS installation, on a PiKVM, on a Salt master or with a real dnf or pacman. The libdnf regions are compiled and run on their own, not as part of the whole library.

No commit has a `Signed-off-by` or `Co-authored-by` line, and none is signed.

## How it was checked

`verify.sh` makes a shared clone per repository in a scratch directory, applies the patches, compares each tree with `trees.json` and runs the harness. "Before" is the base commit, with the test commit for qubes-infrastructure-mirrors. "After" has every patch. Each "before" run has to fail and each "after" run has to pass. Shell scripts are also checked with `dash -n`, Python files are parsed, and the Python of qubes-infrastructure-mirrors is checked with black. The scratch directory is removed at the end.

```
REPOS_DIR=/path/to/checkouts ./verify.sh
```

The header of the script lists the tools it needs. The libdnf harness needs network access to clone libdnf 0.55.2, or a clone in `LIBDNF_UPSTREAM`. `style-check.log` has the mechanical checks of the commit messages and shapes, with no failures.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the findings | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |
| Patches, harnesses, this page and all checks | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Cross-family review of the patches, harnesses and this page | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |

Gemini models wrote none of the patches or text.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, tests and this page, Gemini 4 Neon reviewed them, and nothing was checked by hand.
