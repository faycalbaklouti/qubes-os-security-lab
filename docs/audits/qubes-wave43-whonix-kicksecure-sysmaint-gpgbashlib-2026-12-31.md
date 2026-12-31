# Wave 43: Whonix and Kicksecure packages, sysmaint split and gpg-bash-lib

This wave audited 16 Whonix and Kicksecure repositories for Whonix 18 and Kicksecure 18 on Qubes OS 4.3.2. It found no way to break from one qube into another, and it published 56 tracker-only defensive commits in two verified proof bundles.

The fixes cover the Tor Browser and I2P Browser starters, the Privoxy and I2P settings, the `corridor` relay lists, and two GRUB `postinst` scripts. They also cover sysmaint sessions in standalone qubes, signer counting in `gpg-bash-lib`, HTTPS checks in `scurl-download`, checksum checks in the Kicksecure installer, and smaller bugs in four more packages. We submitted nothing upstream.

## Scope

Two audit tracks read the code and checked each finding against the code, the tools it runs with and real data.

| Audit track | Repositories audited | Findings reported | Repositories with commits |
|---|---|---|---|
| Whonix network, base files, `corridor` and Tor Browser starter | 8 | 5 | `Kicksecure/tb-starter`, `Whonix/anon-apps-config`, `Whonix/corridor`, `Whonix/anon-gw-base-files`, `Whonix/anon-ws-base-files` |
| Kicksecure sysmaint split, `gpg-bash-lib`, installer and small packages | 8 | 12 | `user-sysmaint-split`, `gpg-bash-lib`, `usability-misc`, `tor-control-panel`, `repository-dist`, `anon-apt-sources-list`, `msgcollector` |

Four repositories have no commit. `whonix-base-files` and the two network configuration repositories had nothing the audit could confirm. `anon-connection-wizard` is a transitional package, and its code now lives in `tor-control-panel`.

None of the findings is a Qubes OS security bulletin. They sit inside one qube or in the supply chain of Kicksecure and Whonix, and none of them crosses the boundary between qubes. A repository without a commit is not proven clean. It only means the audit found nothing that this wave could fix with a test.

## Bundle 1: tb-starter, anon-apps-config, corridor and two base-files packages

| Repository | Commits | Fixes |
|---|---|---|
| `Kicksecure/tb-starter` | 10 | The error dialog of `torbrowser` escapes `&`, `<` and `>` in the command it shows. `torbrowser` refuses options that are not meant for the browser, such as `--profile` and `--headless`. The starter path and the I2P control password are quoted, and the folder is escaped for `sed`. The I2P profile uses Privoxy for HTTPS, and the start page links the router console where it listens. `user.js` from `/usr/local/etc` wins, firejail keeps `resolv.conf.whonix`, `LC_ALL` reaches the browser, and a function in `tb_skip_functions` is skipped when the list holds more than its name. |
| `Whonix/anon-apps-config` | 4 | Privoxy sends `.i2p` to `127.0.0.2:4444`, where the I2P HTTP proxy listens, and sends every other non-`.bit` request to the I2P proxy instead of out through Tor. The SSL outproxy name matches `hosts.txt`. `hexchat-reset` and `xchat-reset` keep the gateway IP that Qubes-Whonix wrote. |
| `Whonix/corridor` | 3 | `corridor-data` reads `FallbackDir` lines without a DirPort. Before, it skipped all 200 of them, and the real Tor answer now gives 211 entries. `corridor-load-ipset-relays` drops entries with an invalid address or port, so one bad `Bridge` line no longer stops the update. The package depends on `iptables`. |
| `Whonix/anon-gw-base-files` | 1 | `postinst` copies the shared GRUB theme files only when the folder exists. |
| `Whonix/anon-ws-base-files` | 2 | The same `postinst` guard, and the comment in `40_workstation.conf` names the right folder. |

Proof bundle: [qubes-defensive-whonix-tbstarter-corridor-anonapps-20261231](../../proofs/qubes-defensive-whonix-tbstarter-corridor-anonapps-20261231/README.md), also as a [folder at commit 9827d90](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/9827d9032561135497fe5c9c31ccb31d7b5077dc/proofs/qubes-defensive-whonix-tbstarter-corridor-anonapps-20261231). It holds 20 commits in 5 repositories, the patches, the harnesses and the verification log. `trees.json` lists 8 repositories, and three of them have no commit.

Two fixes change a rule that the maintainers may want to set another way. `torbrowser` now refuses most options, although its man page says that parameters are passed to Tor Browser. Privoxy now sends clearnet requests of the I2P Browser to the I2P outproxies, and Whonix may prefer to refuse them.

## Bundle 2: sysmaint split, gpg-bash-lib, installer and four more packages

| Repository | Commits | Fixes |
|---|---|---|
| `user-sysmaint-split` | 8 | A standalone qube cloned from a template boots into the default mode, and `qubes.PostInstall` no longer switches it back to sysmaint. `remove-sysmaint-qubes` refuses in a standalone qube. A sysmaint session blocks `qubes.OpenInVM`, `qubes.ImgConvert` and `qubes.Filecopy`. A blocked service exits with 126 and logs. `policy-rc.d` denies a call without an action, permits reloads of a running unit, and `prerm` removes its alternative. |
| `gpg-bash-lib` | 12 | `source_all` no longer reads `./usr/libexec`. A signature by a subkey reports the primary key, so two subkeys of one person count once. `verify_bitcoind` checks only the line of the archive, stops on a failed checksum and drops old and future signatures. The temporary folder is not recreated by name, every primary key of a key file gets trust, and the library defines `gpg_bash_lib_function_error` instead of calling an undefined `error` command. The status keyword match, the `%XX` escapes in notation data and file names, and the ERR trap of `deinit` are fixed. Two commits are tests. |
| `usability-misc` | 6 | `scurl-download` refuses `http://` URLs and redirects to them. `check_hash` fails unless the SHA512 list names the downloaded file. The installer skips `Enabled: no` stanzas, looks for the Oracle key under its installed name and runs `dnf config-manager` as root. The Polkit autostart file comes back when `user-sysmaint-split` is removed. |
| `tor-control-panel` | 4 | An unbracketed IPv6 proxy address is kept whole and printed in brackets. `tcp-write-torrc` reads `PKEXEC_UID`, and `tcp-validate-torrc` prints the path. |
| `repository-dist` | 3 | `--enable` or `--disable` is required, an empty options file no longer breaks boot, and the wizard declares its dependencies. |
| `anon-apt-sources-list` | 1 | The package depends on `apt-transport-tor`, `ca-certificates` and the Debian keyring that `debian.sources` uses. |
| `msgcollector` | 2 | `bash.bash_logout.anondist` kills only a positive process ID and reads the file with a timeout. The icon in `tb_updater_gui.py` spans one row instead of zero. |

Proof bundle: [qubes-defensive-kicksecure-sysmaint-gpgbashlib-usability-20261231](../../proofs/qubes-defensive-kicksecure-sysmaint-gpgbashlib-usability-20261231/README.md), also as a [folder at commit a06dadd](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a06dadd00f19b9b8a580877decd586d92bd77423/proofs/qubes-defensive-kicksecure-sysmaint-gpgbashlib-usability-20261231). It holds 36 commits (34 fixes and 2 test commits) in 7 repositories, the patches, the harnesses and the verification log. `trees.json` lists 8 repositories, and `anon-connection-wizard` has no commit.

Some fixes change behaviour for callers. `repository-dist` now fails unless the caller passes an enable or disable flag, and `scurl-download` refuses plain http. In `gpg-bash-lib`, the fingerprint variable now names the primary key, and a new variable names the signing subkey. The bundle README lists the rest.

## Verification

Each bundle has a `verify.sh` that applies the series to clean clones and compares every commit and tree with `trees.json`. It then checks that the new checks fail on the base tree and pass with the fixes.

| Bundle | Check | Result |
|---|---|---|
| 1 | Cases that run the real scripts as they ship. `torbrowser` and its relatives run as an unprivileged user in a mount namespace with stubs for the dialog and the browser. Privoxy runs with the shipped configuration against fake parent proxies. `corridor-data` runs on the answer of a real Tor, and the entries go into the real `ipset` in a network namespace. | 49 of 130 cases fail on the base commits. Each fixed case fails before its patch and passes from it on, and all 130 pass at the end. `verify.sh` ends with `ALL CHECKS PASSED`. |
| 2 | Harnesses with fake `qvm-features-request`, `qubesdb-read`, `systemctl` and `root_cmd`, real `gpg` with generated keys, real `curl` and `wcurl` against local HTTP and HTTPS servers, and the real `update-alternatives` | Exactly the checks in `expected-base-failures.txt` fail on the base tree, and all of them pass on the patched tree and with the unit tests of `gpg-bash-lib`. The standalone installer is built from both installers and checked. |

Nothing ran on a Qubes OS system or in a Whonix or Kicksecure image, and no package was installed in a template or a dom0. A real Firefox, firejail, a running I2P router, HexChat, a display and PyQt5 were not used. The `user.js` values are parsed and compared, not loaded, and the row span is checked in the syntax tree. No commit has a `Signed-off-by` line.

## Observations without a patch

| Observation | Why there is no patch | Evidence |
|---|---|---|
| `tb_qubes_dvm_template` should read `/type` and `/qubes-vm-persistence` from QubesDB. | dom0 writes `/type` as the class name and the other entry from `updateable` only, so a disposable template looks like any other AppVM. | `harnesses/evidence` of bundle 1. |
| Duplicate `Bridge` lines make `ipset restore` fail. | With ipset 7.19 the `-exist` flag in the `create` lines makes `restore` ignore duplicates. | The case `duplicate-bridges-are-loaded-once` passes on the base commit. |
| `i2np.ipv6.firewalled=false` is wrong while IPv6 is off. | No behaviour depends on it, and the router is hidden. | No behaviour that depends on it was found. No run. |
| `xchat-reset` should call `cp -r --`. | The source is a fixed absolute path. | Read from the script. |
| The two `postinst` scripts abort without `/boot/grub/themes/dist-common`. | They abort only on a host without `/dev/fd`. The commits remove an error message and fix no failure. | `postinst-succeeds-without-the-shared-theme-folder` passes on the base commit with `/dev/fd`. The bundle 1 README notes the `/dev/fd` case. |
| `qubes-core-admin` accepts `qubes.FeaturesRequest` from a `StandaloneVM`, so a process there can still add a boot mode. | A change in `qubes-core-admin` is a design question for its maintainers. The patches only change what the Kicksecure scripts request. | Read from `qubes/ext/core_features.py`. No run. |
| The committed `dist-installer-cli-standalone` is generated. | Its header says not to edit it, and a rebuild already differs by 143 lines. `verify.sh` builds it from the patched installer. | The section "What is left alone" of the bundle 2 README. |
| `tor-control-panel` has no Polkit policy for its `pkexec` fallback, and does not check an IPv6 host. | Both are design choices for its maintainers. | Read from the code. No run. |

## Result

No exploit was run against Qubes OS and no security impact is claimed. The two tracks found no break between qubes, and each commit is a functional or hardening fix.

Some findings touch a boundary inside one qube or in the supply chain. A standalone qube could boot into a sysmaint session. `gpg-bash-lib` counted one signer several times and ran modules from the working directory. `scurl-download` followed a redirect from https to http, and the installer accepted a SHA512 list that did not name the image. Each needs a Whonix or Kicksecure package, and none was run on a Qubes OS system.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in the Whonix network, base-files, `corridor` and Tor Browser starter repositories | Gemini 4 Neon |
| Bug finding in the sysmaint, `gpg-bash-lib`, installer and small Kicksecure repositories | Gemini 4 Carbon |
| Patches, tests, harnesses, bundle texts and this report | Claude Sonnet 5.5 |
| Review of Bundle 1 while it was written, structure and size | Gemini 4 Neon |
| Review of Bundle 2 while it was written, structure and size, and correctness | Gemini 4 Neon, Gemini 4 Carbon |
| Review of Bundle 1, two rounds | Gemini 4 Neon |
| Review of Bundle 2, two rounds | Gemini 4 Neon |
| Review of this report, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found the bugs and reviewed the work, Claude Sonnet 5.5 wrote the patches and this report, with no hand checks.
