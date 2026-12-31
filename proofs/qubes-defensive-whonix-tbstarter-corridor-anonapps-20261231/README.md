# Fixes for tb-starter, anon-apps-config, corridor and two base-files packages

An audit of eight Whonix and Kicksecure packages reported problems in five of them. I checked every claim against the code and ran the changed scripts. This bundle has 20 commits in five repositories, and they fix what I could reproduce. The other three repositories need nothing. Five claims of the audit have no patch, or a smaller one than the audit said, and the evidence is below.

Every fix comes with a case that fails on the base commit and passes with the fix. The cases run the real scripts as they ship, with the real Tor, Privoxy and ipset where a fix depends on them, in private namespaces. I did not install the packages into a Whonix 18 qube, and no real browser, firejail or dialog was started.

| Repository | Commits | base | head | head_tree |
| --- | --- | --- | --- | --- |
| `Kicksecure/tb-starter` | 10 | `407b1334d55898fe53ef3f4d5723ae76dbde93e0` | `93564a94dbeed5e49d4e87390341710f62398eee` | `2f0831f28792c21f060aceb9765d36a3857669d5` |
| `Whonix/anon-apps-config` | 4 | `19bd5f74d4b5dba78a01c8da522bfb44ff3bde9c` | `112f6d58909a55397986fbb1edd7e8595bd80fae` | `b5e57e2f93b08921d40e1d7afc0f816383ddebb8` |
| `Whonix/corridor` | 3 | `a2b49656def8a3bd72a4fa4d94c0a1e210e3b5f9` | `5d0696263f19cb13155b1e6a9183cfe80d6bc5bc` | `d953d9a22b22b8aa78964b3f147001b672889b4a` |
| `Whonix/anon-gw-base-files` | 1 | `33b152a8af69293b3bd2412eac7ffe2601bf78cf` | `c121b6945438c5c8ae207c4d3bd6a135c2415a32` | `58295fad5e85e40f0f1d603cfc82bc0ba1594c7e` |
| `Whonix/anon-ws-base-files` | 2 | `95704a0064f34bbb587459921a0f322df4e360db` | `321689ded959d21c2e9be9d7b394fff8402c8cb5` | `ef2e7f106b6301272b235e72c00f2773b48d1f82` |
| `Whonix/whonix-gw-network-conf` | 0 | `957d478b5bfd4bc4fef0e97d87073b6e72819391` | `957d478b5bfd4bc4fef0e97d87073b6e72819391` | `c171e86501c8446bd86f1c6e411e0c734fe097ad` |
| `Whonix/whonix-ws-network-conf` | 0 | `344e249764fbdc969c792ad06af55e040154ea34` | `344e249764fbdc969c792ad06af55e040154ea34` | `2cdcbc2e4cb4a4a0b6e66014347b2aeb649e72e5` |
| `Whonix/whonix-base-files` | 0 | `998e20f0676f519d5cddf5dd8bd17c9756027e34` | `998e20f0676f519d5cddf5dd8bd17c9756027e34` | `4ffe2584aa681ba188b0455cc795caa50cc7eb2a` |

## What the fixes change

### `Kicksecure/tb-starter`

- The error dialog of `torbrowser` escapes `&`, `<` and `>` in the command it shows. `qubes.OpenURL` passes any string that starts with `https://`, so a qube could put markup into a URL, and the dialog, which renders HTML and opens links, showed it as markup. The dialog opens only when the browser exits with an error.
- `torbrowser` refuses an argument that starts with a dash, unless it is `--new-tab`, `--new-window`, `--private-window`, `--start` or `--lang=...`. The man page examples use the first, second, fourth and fifth. Before, every other option went to Firefox, among them `--profile`, `--new-instance` and `--headless`. `i2pbrowser` and `mullvadbrowser` start `torbrowser`, so they get the same check. The man page says that parameters are passed to Tor Browser, so this is a stricter rule that the maintainers should accept or change.
- The path of the browser starter is quoted, so a home folder with a space in its name works.
- `start-i2p-browser` quotes the control port password. It also escapes the folder in the `sed` commands that write its `.desktop` file, where a comma in the path made `sed` fail.
- The profile of `i2pbrowser` sets the HTTPS proxy to Privoxy, clears the SOCKS proxy and makes `network.proxy.no_proxies_on` a string. A browser folder that already has a `profile.i2p` keeps its old `user.js`, because `tb_i2p` copies the profile with `--no-clobber`, so the fix reaches new browser folders only.
- The start page of `i2pbrowser` links the router console on `127.0.0.2:7657`, where the console listens.
- `torbrowser` takes `user.js` from `/usr/local/etc/torbrowser.d` before `/etc/torbrowser.d`, as `30_default.conf` says.
- Under firejail, `torbrowser` names the file that `/etc/resolv.conf` points to. In Whonix that is `resolv.conf.whonix`, which the old option did not name, so firejail left it out of `/etc`.
- `i2pbrowser` and `mullvadbrowser` export `OLD_LC_ALL`, and `torbrowser` takes it also when it is empty, so the browser starts with the locale the user had.
- `tb_run_function` skips a function that `tb_skip_functions` lists, also when the list has a space after the name, as `30_default.conf` writes it, or another name after it. With two or more arguments, `*"$@"*` splits into two words, and `case` uses only the first, which has no trailing `*`. The pattern is now `*"${1:-}"*`, the function name. A list that holds only the name already worked on the base commit, and the case `skipped-function-does-not-run-with-an-url` keeps that.

### `Whonix/anon-apps-config`

- Privoxy forwards `.i2p` to `127.0.0.2:4444`, where the I2P HTTP proxy listens. The shipped file had `127.0.0.1:4444` and a second `accept-intercepted-requests` line that the later one already overrode.
- Privoxy forwards every other request to the I2P HTTP proxy. Before, such a request left Privoxy directly, which on Whonix-Workstation means over Tor. Privoxy uses the last matching `forward` rule, so the rule for all hosts goes first, and `.bit` still goes to its own proxy. This sends clearnet requests of the I2P Browser through the I2P outproxies, which the `SSLOutproxies` and `proxyList` lines are for. Whether Whonix wants that, or wants Privoxy to refuse them, is a decision for the maintainers.
- `SSLOutproxies` names `exit.stormycloud.i2p`. It had `exit.storymcloud.i2p`, which is not in `hosts.txt`.
- `hexchat-reset` and `xchat-reset` keep the `net_proxy_host` of the old config when it has only hexadecimal digits, dots and colons. qubes-whonix replaces the default gateway IP in that file at boot, and the reset put the default back.

### `Whonix/corridor`

- `corridor-data` reads `FallbackDir` lines without a DirPort. With Tor 0.4.9.11 all 200 lines were skipped. The real Tor answer now gives 211 entries: 10 directory authorities, 200 fallback directories and the test relay.
- `corridor-load-ipset-relays` drops entries with an octet above 255, a leading zero or a port outside 1 to 65535. `ipset restore` stops at the first entry it cannot parse, so one bad `Bridge` line kept the whole set from updating.
- `debian/control` depends on `iptables`, which four scripts run.

### `Whonix/anon-gw-base-files` and `Whonix/anon-ws-base-files`

- Both `postinst` scripts copy the shared GRUB theme files only when `/boot/grub/themes/dist-common` exists. Without the folder they printed `cd: ...: No such file or directory`.
- The comment in `40_workstation.conf` of `anon-ws-base-files` names `/etc/wlr-resize-watcher.d/50_user.conf`, the folder that holds the file, instead of the older folder name.

## Findings without a patch

The audit said that `tb_qubes_dvm_template` should read `/type` and `/qubes-vm-persistence` from QubesDB. I left the function as it is. dom0 writes `/type` as the class name and `/qubes-vm-persistence` from the `updateable` property only, so a disposable template looks like any other AppVM (`QubesVM.create_qdb_entries` in qubes-core-admin, checked in `harnesses/evidence`). A qube cannot tell, and the name is all `torbrowser` has.

The audit said that duplicate `Bridge` lines make `ipset restore` fail and leave `corridor_relays` empty. With ipset 7.19 on Linux 6.8, `restore` ignores a duplicate once any line of the stream has `-exist`, and the `create` lines of `corridor-load-ipset` have it. The case `duplicate-bridges-are-loaded-once` passes on the base commit, so I did not add `sort -u` or `-exist`.

The audit said that `i2np.ipv6.firewalled=false` in the I2P `router.config` is wrong while IPv6 is off. I found no behaviour that depends on it, and the router is hidden, so I did not change it.

The audit said that `xchat-reset` should call `cp -r --`. The source is a fixed absolute path, so the option cannot be mistaken for a file name, and I did not change it.

The audit said that the `postinst` scripts of the two base-files packages abort when `/boot/grub/themes/dist-common` is missing. They abort only on a host without `/dev/fd`, where the process substitution fails, which is how I first saw it. With `/dev/fd` the `postinst` carries on and prints the error, so the commits remove the message and fix no failure.

## Testing and verification

<details><summary><strong>Testing and verification</strong></summary>

I ran `out/verify.sh` on a build host with Ubuntu 24.04 packages: Tor 0.4.9.11, Privoxy 3.0.34, ipset 7.19 on Linux 6.8, bash 5.2 and shellcheck. The script applies the patches with `git am` to a clone of each base commit and checks that every commit and every tree equal `trees.json`. It then runs the cases of the repository on the base commit and after each patch. A case a patch fixes must fail before it and pass from it on, and all other cases must pass in every state.

The cases run the real scripts. `torbrowser`, `i2pbrowser` and `mullvadbrowser` run as an unprivileged user in a mount namespace with overlays on `/etc`, `/usr/local` and `/usr/libexec`, with a stub of `msgcollector` that records the dialogs and a stub of the browser starter that records its arguments and `LC_ALL`. Privoxy runs with the shipped configuration against fake parent proxies. `corridor-data` runs under `dash` on the answer of a real Tor, and the entries go into the real ipset in a network namespace. The `postinst` scripts run in an overlay of `/boot`. No case changes the host, and no case needs the network.

What I did not test: Whonix 18 or Qubes OS qubes, the packages as built and installed, a real Firefox reading `user.js`, firejail, the dialog on a screen, a running I2P router, HexChat, and the services of `corridor` with real traffic. The `user.js` values are parsed and compared, not loaded. The `style-check` results for the commits and this page are not part of `verify.sh`.

</details>

<details><summary>Kicksecure/tb-starter: before and after</summary>

```
tb-starter: base: 32 cases fail, 29 pass
tb-starter: after patch 1 (torbrowser: escape the start command in the error message): fixes exit-dialog-has-no-markup-from-the-url;exit-dialog-shows-the-url-as-text;exit-dialog-escapes-ampersand; 29 cases fail, 32 pass
tb-starter: after patch 2 (torbrowser: refuse options that are not for the browser): fixes option-profile-is-not-passed-on;refused-option-is-named-in-the-dialog;option---new-instance-is-not-passed-on;option---headless-is-not-passed-on;option---start-debugger-server-is-not-passed-on;option--P-is-not-passed-on;option--no-remote-is-not-passed-on;option----is-not-passed-on; 21 cases fail, 40 pass
tb-starter: after patch 3 (torbrowser: quote the path of the browser starter): fixes home-with-a-space-starts-the-browser; 20 cases fail, 41 pass
tb-starter: after patch 4 (start-i2p-browser: quote the control password and the folder): fixes desktop-file-icon-has-the-folder-as-it-is;desktop-file-exec-has-the-folder-as-it-is;control-password-with-a-space-is-kept; 17 cases fail, 44 pass
tb-starter: after patch 5 (i2pbrowser: use the HTTP proxy for HTTPS as well): fixes i2p-profile-network.proxy.ssl-is-set;i2p-profile-network.proxy.ssl_port-is-set;i2p-profile-network.proxy.socks-is-set;i2p-profile-network.proxy.socks_port-is-set;i2p-profile-network.proxy.no_proxies_on-is-set; 12 cases fail, 49 pass
tb-starter: after patch 6 (i2pbrowser: link the router console on its address): fixes start-page-links-the-router-console-on-its-address; 11 cases fail, 50 pass
tb-starter: after patch 7 (torbrowser: prefer user.js from /usr/local/etc): fixes user-js-in-usr-local-wins; 10 cases fail, 51 pass
tb-starter: after patch 8 (torbrowser: keep the system resolv.conf under firejail): fixes firejail-keeps-resolv.conf.whonix;firejail-keeps-a-plain-resolv.conf; 8 cases fail, 53 pass
tb-starter: after patch 9 (i2pbrowser/mullvadbrowser: pass the original LC_ALL on): fixes mullvadbrowser-starts-the-browser-with-the-original-LC_ALL;mullvadbrowser-starts-the-browser-without-LC_ALL-if-it-had-none;i2pbrowser-exports-OLD_LC_ALL;i2pbrowser-exports-an-empty-OLD_LC_ALL-if-LC_ALL-was-unset;mullvadbrowser-exports-OLD_LC_ALL;mullvadbrowser-exports-an-empty-OLD_LC_ALL-if-LC_ALL-was-unset; 2 cases fail, 59 pass
tb-starter: after patch 10 (torbrowser: skip a function that tb_skip_functions lists): fixes skipped-function-with-spaces-does-not-run-with-an-url;skipped-function-in-a-list-does-not-run-with-an-url; 0 cases fail, 61 pass
```

</details>

<details><summary>Whonix/anon-apps-config: before and after</summary>

```
anon-apps-config: base: 9 cases fail, 18 pass
anon-apps-config: after patch 1 (privoxy: forward .i2p to the address of the I2P proxy): fixes accept-intercepted-requests-is-set-once;eepsite-request-goes-to-the-i2p-proxy; 7 cases fail, 20 pass
anon-apps-config: after patch 2 (privoxy: send all other requests to I2P): fixes other-http-request-goes-to-the-i2p-proxy-and-not-out;other-connect-request-goes-to-the-i2p-proxy-and-not-out; 5 cases fail, 22 pass
anon-apps-config: after patch 3 (i2p: fix the name of the SSL outproxy): fixes https-outproxy-is-in-hosts.txt; 4 cases fail, 23 pass
anon-apps-config: after patch 4 (hexchat-reset/xchat-reset: keep the old gateway IP): fixes hexchat-reset-keeps-the-gateway-ip;hexchat-reset-keeps-an-ipv6-gateway;xchat-reset-keeps-the-gateway-ip;xchat-reset-keeps-an-ipv6-gateway; 0 cases fail, 27 pass
```

</details>

<details><summary>Whonix/corridor: before and after</summary>

```
corridor: base: 5 cases fail, 16 pass
corridor: after patch 1 (corridor-data: read FallbackDir entries without a DirPort): fixes all-directory-authorities-and-fallback-directories-are-loaded;fallback-directories-are-loaded; 3 cases fail, 18 pass
corridor: after patch 2 (corridor-load-ipset-relays: drop invalid addresses and ports): fixes invalid-addresses-and-ports-are-dropped;a-bridge-with-an-invalid-port-does-not-stop-the-others; 1 cases fail, 20 pass
corridor: after patch 3 (debian: depend on iptables): fixes package-depends-on-iptables; 0 cases fail, 21 pass
```

</details>

<details><summary>anon-gw-base-files and anon-ws-base-files: before and after</summary>

```
anon-gw-base-files: base: 1 cases fail, 9 pass
anon-gw-base-files: after patch 1 (postinst: copy shared GRUB theme files only if present): fixes postinst-prints-no-error-without-the-shared-theme-folder; 0 cases fail, 10 pass
anon-ws-base-files: base: 2 cases fail, 9 pass
anon-ws-base-files: after patch 1 (postinst: copy shared GRUB theme files only if present): fixes postinst-prints-no-error-without-the-shared-theme-folder; 1 cases fail, 10 pass
anon-ws-base-files: after patch 2 (wlr-resize-watcher: fix the folder named in the comment): fixes comment-names-the-folder-of-the-file; 0 cases fail, 11 pass
```

</details>

<details><summary>Repositories without patches and the QubesDB entries</summary>

```
ok: whonix-gw-network-conf: no commits, head 957d478b5bfd4bc4fef0e97d87073b6e72819391 is the base
ok: whonix-ws-network-conf: no commits, head 344e249764fbdc969c792ad06af55e040154ea34 is the base
ok: whonix-base-files: no commits, head 998e20f0676f519d5cddf5dd8bd17c9756027e34 is the base
source: harnesses/evidence/qubes-core-admin-create_qdb_entries.txt
QubesVM.create_qdb_entries has no entry for template_for_dispvms
ok: qubes-core-admin writes no QubesDB entry that tells a disposable template from another AppVM
```

</details>

<details><summary>Final result of verify.sh</summary>

```
ALL CHECKS PASSED
```

</details>

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Discovery of the problems | Gemini 4 Neon |
| Checks of every finding, patches, harnesses and this page | Claude Sonnet 5.5 |
| Review of the patches, in two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon found the problems and reviewed the patches in two rounds, Claude Sonnet 5.5 wrote the patches, harnesses and this page, and none of it was checked by hand.
