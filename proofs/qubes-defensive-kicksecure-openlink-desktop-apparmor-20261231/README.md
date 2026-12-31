# Fixes for desktop-config-dist, open-link-confirmation, tb-default-browser, setup-dist, initializer-dist, kicksecure-welcome-page and two AppArmor profiles

This directory has 17 commits in eight Kicksecure repositories. An audit of 14 packages found problems in these eight. I checked every claim against the code, ran the changed files and fixed what I could reproduce. The other six packages need no patch. I have not sent anything upstream.

Opening a local HTML or XML file with `xdg-open` made `open-link-confirmation` call itself again and again. It showed dozens of dialogs and never opened the file. The same happened through `qubes.OpenInVM`. On a laptop, the brightness tool of `desktop-config-dist` passed the percentage through a file in a directory that every local user could write to. Another user could plant a symlink there. At login the agent then overwrote a file of the logged-in user, and the root handler read the file behind the link and printed its value in an error message. This stays inside one machine, and none of the problems crosses a qube boundary. I did not run any of this in a Qubes or Whonix 18 qube, with a real `privleapd`, with a real Tor Browser or from a live ISO.

## Scope

| Repository | Commits | base | head | head_tree |
| --- | --- | --- | --- | --- |
| `Kicksecure/desktop-config-dist` | 6 | `f56c393e97f952ad47b3ed4414dec19073fec047` | `63e4dbf8f4076fd39737f1d0e3f2016284b932a0` | `242c98b49debb1ae45b7a75096c18732df6bace5` |
| `Kicksecure/open-link-confirmation` | 4 | `064fb33cfbbfd9559f4fcdc9e07a482280eff0c3` | `bf7096e75e63756c3cd50c92f436fd8b06be13f2` | `b036548cef26366ed3bf565f065e094eea4b1a46` |
| `Kicksecure/tb-default-browser` | 1 | `e595429802eab29f5c531967d6652b5bf8c013ca` | `29dfbfef3fb2bb32d8feaf1e1b38ff83369ebe6a` | `00a3719163d0e6f1407c8b60b36a8fca1d49be80` |
| `Kicksecure/setup-dist` | 2 | `2b0e3eaca22525e757fb4255548a6c3ac075ec62` | `bdf989705b159aa5f0d4480c4e8c9e6b9a7cb9da` | `93d415db7629e78af7fa5b6086e4ebbd937f592f` |
| `Kicksecure/initializer-dist` | 1 | `c79c9b03db52ab49b9e52522e74791ea435dfae8` | `20161e97c4452dcbb97673817322a33533872843` | `c714789879c49aa7adc72dc0aa93e714a215281a` |
| `Kicksecure/kicksecure-welcome-page` | 1 | `d7e32e607937dcdc1520885aec023b70d1298b70` | `576edae6bf86958ea67538934bf526eec9760b85` | `c9079e5e6a3de529e6bc6a40f456d6a3414c88b7` |
| `Kicksecure/apparmor-profile-torbrowser` | 1 | `20ebdcd71608c3813354f5f84731fe4729ed846b` | `1807bda0d8c431b3b3534df496963bad76135400` | `7d32ada435e90dc467ac6ffedf937730342764ac` |
| `Kicksecure/apparmor-profile-thunderbird` | 1 | `92e10661079fdf1f7e3bc4f62930199734041993` | `18af338e937633905b4a0fc585cee675230decfc` | `1b75ab797f65a07863f471e68ee782c87672f85f` |
| `Kicksecure/apparmor-profile-hexchat` | 0 | `d5d3e65c0e4cb1e7c3524e7937cbce20c2f30217` | `d5d3e65c0e4cb1e7c3524e7937cbce20c2f30217` | `7946d19cca713cd88f5b69365a12291a141f52b2` |
| `Kicksecure/serial-console-enable` | 0 | `6c8249cf52acaa1555176140c3b528d453f13f82` | `6c8249cf52acaa1555176140c3b528d453f13f82` | `ee66c1e19aedc046b365c37fd18ec583e82e0d01` |
| `Kicksecure/kicksecure-network-conf` | 0 | `753f899d6b12105ff42515da6bf189aa5c93c893` | `753f899d6b12105ff42515da6bf189aa5c93c893` | `293a11f20f3177bfad0b65d25ae7918470d0cbd1` |
| `Kicksecure/kicksecure-base-files` | 0 | `8e68f40e8c26baaa1c19dc29445960a68cd5cda8` | `8e68f40e8c26baaa1c19dc29445960a68cd5cda8` | `4d0ec52a8dda62ac7073eccf24991fc9fac62dcf` |
| `Kicksecure/dist-system-metadata` | 0 | `d7fb3230e7795769fbb2620a9b67a8f7dba66d15` | `d7fb3230e7795769fbb2620a9b67a8f7dba66d15` | `bf688fcdbe0ea605323ce0e81e5ab0dd221f43fd` |
| `Whonix/whonix-welcome-page` | 0 | `0b1450cd5adae40d15572f79cf7891c225bb33a6` | `0b1450cd5adae40d15572f79cf7891c225bb33a6` | `b17e54d5ca9f5afd9f190c73f03003b8290a647e` |

`head` is the last commit of the series. Applying the patches with `git am --committer-date-is-author-date` gives the same commit hashes and trees again, and `verify.sh` checks that. `desktop-config-dist` has 74 changed lines in six commits for six separate problems, and the largest commit has 32. `open-link-confirmation` has 74 changed lines in four commits for four separate problems, and the largest commit has 55, because it decodes a `file:` URI in one function. The six repositories with 0 commits were audited too. They had no problem that was both new and real.

## What the fixes change

### `Kicksecure/desktop-config-dist`

- The brightness percentage goes to the handler over stdin. The directory `/run/backlight-tool-dist` and its tmpfiles entry are gone. The privleap action `backlight-tool-dist-handler-set` has `StreamStdin=true`, the handler reads at most 8 characters, and it now checks the range 1 to 100 itself.
- `livecheck` decodes only a backslash with exactly three octal digits. Before, a drive named `Backup 20260512` raised an exception in the mount watcher. A drive named `USB 2026` showed a wrong character.
- `livecheck` escapes mount paths before it puts them into the status window. A drive label with markup or a link no longer shows up as markup or a link.
- `backlight-tool-dist` uses PyQt6. The package depends on PyQt6 and `livecheck` already uses it. Before, the tool imported PyQt5 and did not start without it.
- `livecheck` names the argument that it does not recognize, and the D-Bus service file starts it in GUI mode like `livecheck.service` does.

### `Kicksecure/open-link-confirmation`

- A local file whose handler is `x-www-browser.desktop`, or that no application handles, is opened in a browser. Before, the script called `xdg-open`, which started the script again.
- Every `file:` URI counts as a file, in any letter case, with any host or target. Before, the script took some of them for a link: a URI in capital letters, with the host `localhost`, or with a fragment, a query or an escaped space. If only files needed confirmation, it opened them in the browser without a dialog. Now it confirms them like a file. It takes the path for the type lookup, for `xdg-open` and for the editor on a gateway from the URI, without query and fragment and with the escapes decoded. `xdg-open` knows only a lowercase `file:///` URI.
- The application that the script starts gets the locale of the caller back. The script used to leave `LC_ALL=C` set.
- The helper `env-generator-emit` is linked into the generators of the systemd user manager. Its services get `BROWSER` and the XDG variables now.

### `Kicksecure/tb-default-browser`

`whichbrowser` starts with an empty `browser` variable. Before, a `browser` variable in the environment of the caller was run instead of Tor Browser when `/etc/torbrowser-default-browser` did not exist.

### `Kicksecure/setup-dist`

The two privleap actions whose scripts were deleted are removed. `setup-dist` also skips its password notice when the privleap action behind it is missing. That action comes from `systemcheck`, which can be removed. Before, the missing action ended `setup-dist` with an error.

### `Kicksecure/initializer-dist`

`75_growfs` adds `x-systemd.growfs` to the root line only. Before, it added the option to every line that had a UUID path and `defaults`, such as the lines of the boot and home partitions. It skipped a root line in the form of the Debian installer. On a line with tabs it put the option after the last field.

### `Kicksecure/kicksecure-welcome-page`

The transparency report link in the search engine list uses `https://`, as the other four links to that page do.

### `Kicksecure/apparmor-profile-torbrowser`

Four rules have the owner qualifier now: the two shared memory names of Chromium and Firefox, and the two dconf paths.

### `Kicksecure/apparmor-profile-thunderbird`

A new postinst and postrm reload `usr.bin.thunderbird` when that profile exists and AppArmor is enabled. Rules of the local include then apply, or stop applying, as soon as the package is installed, upgraded or removed. The package does not use `dh_apparmor`. It would recreate a local include that the administrator deleted, and on purge it would remove files of the thunderbird package.

## What I left alone

- `kanshi.service` is a user unit, but its install section names two system targets that the user manager does not have. I cannot tell which target is meant.
- `open-link-confirmation` joins several arguments into one string. `qvm-open-in-dvm` and `xdg-open` take one argument, and I found no caller that passes more.
- `/usr/sbin/setup-dist-noninteractive` calls `setup-dist`, which refuses root. I found no caller of the script.
- `75_setup-wizard-dist` has none of the guards of its neighbours. I cannot tell whether that is intended.
- The Tor Browser profile still allows `/dev/vboxuser rw`. Guest 3D drivers may need it, and I could not test a VirtualBox guest.
- The Thunderbird profile still allows `/dev/xen/privcmd` and `/dev/xen/xenbus`. The device files are `0600` root on a domU, and I could not test split GPG in a qube.

<details><summary>What the checks run, and what they do not show</summary>

Every fix has a check that fails on the base commit and passes with the patch. The expected failures on the base commit are in `expected-base-failures.txt` in each folder of `harnesses/`, and `verify.sh` compares them exactly.

| Repository | The check runs | It does not show |
| --- | --- | --- |
| `desktop-config-dist` | The real scripts at their real paths in a private mount namespace, with fixture files over `/sys/class/backlight` and `/usr/libexec`, two users, and a stand-in `leaprun` that passes stdin through. The real `livecheck` and `backlight_tool_dist` modules with PyQt6 6.12 on the offscreen platform and two stand-in helper modules. | A real `privleapd`, the real helper-scripts library, a desktop session and a real backlight device. |
| `open-link-confirmation` | The real script with the real `xdg-open`, `xdg-mime` and `file`, with stand-ins for the dialogs, the browser, the editor and the helper-scripts functions. | The real msgcollector dialogs, Tor Browser, `qubes.OpenInVM`, a systemd user manager and the real `manage_lc_all_c.bsh`. |
| `tb-default-browser` | The real `whichbrowser` with a stand-in `torbrowser`. | Tor Browser. |
| `setup-dist` | The package built with `dpkg-buildpackage`, and the real `setup-dist` run as an unprivileged user in a private mount namespace with stand-ins for `dialog`, `leaprun` and the helper-scripts files. | An install, a real `privleapd` and the dialogs. |
| `initializer-dist` | The real `75_growfs` on fixture fstab files in a private mount namespace, with stand-ins for `safe-rm` and `repart-enable`. | A derivative-maker image build and a boot with `systemd-repart`. |
| `kicksecure-welcome-page` | The links in the HTML file. | A browser. |
| `apparmor-profile-torbrowser` | `apparmor_parser` 4.0 compiles the profile and prints each rule with its permissions. | A profile loaded into the kernel and a running Tor Browser. |
| `apparmor-profile-thunderbird` | The package built with `dpkg-buildpackage`. The checks read its control scripts and file list, and run the postinst and postrm in a private mount namespace with stand-ins for `aa-status` and `apparmor_parser`. | An install and a reload on a system with Thunderbird. |

</details>

<details><summary>Failing checks on the base commits</summary>

```
FAIL: another user cannot plant a symlink for the percentage
FAIL: backlight-tool-dist: the slider follows the setting
FAIL: backlight-tool-dist: the window opens with only PyQt6 installed
FAIL: livecheck: a decoded backslash is not decoded again
FAIL: livecheck: a label with a space and digits is decoded
FAIL: livecheck: markup in a mount path is escaped in the window
FAIL: livecheck: shorter labels are decoded to the right characters
FAIL: livecheck: the unrecognized argument is the one that is named
FAIL: no directory in /run is writable by everyone without the sticky bit
FAIL: only the set action of privleap streams stdin
FAIL: the agent does not write through a planted symlink
FAIL: the D-Bus service file starts livecheck like the systemd unit
FAIL: the handler accepts 100 without a newline
FAIL: the handler does not follow a planted symlink or print what is behind it
FAIL: the handler sets 50 percent from stdin
FAIL: the handler sets 5 percent from stdin
FAIL: FILE:/// URI of a text file goes to the application of the file
FAIL: FILE:/// URI with an escaped space of a text file goes to the application of the file
FAIL: a file: URI in capital letters is confirmed like a file
FAIL: a file: URI of a missing file is confirmed like a file
FAIL: a file: URI of another host is confirmed like a file
FAIL: a file: URI with a fragment is confirmed like a file
FAIL: a file: URI with a query is confirmed like a file
FAIL: a file: URI with an escaped space goes to the application of the file
FAIL: a file: URI with an escaped space is confirmed like a file
FAIL: a file: URI with the host localhost is confirmed like a file
FAIL: a file:// URI of a file is confirmed like a file
FAIL: a file:// URI of a file is opened without a dialog when files need no confirmation
FAIL: a link is confirmed and opened in the browser
FAIL: file:// URI of a text file with a fragment goes to the application of the file
FAIL: file:// URI of a text file with a query goes to the application of the file
FAIL: file://localhost URI of a text file goes to the application of the file
FAIL: the browser gets no LC_ALL when the caller had none
FAIL: the browser gets the locale of the caller
FAIL: the editor on a gateway gets the decoded path of a file: URI without the fragment
FAIL: the editor on a gateway gets the path of a file:// URI and the locale of the caller
FAIL: the user manager environment is generated from the profile.d script
FAIL: x-www-browser on a local .html file shows one dialog and opens it
FAIL: xdg-open on a file that no application handles shows one dialog and opens it
FAIL: xdg-open on a local .html file opens it in the browser
FAIL: xdg-open on a local .html file shows one dialog
FAIL: xdg-open on a local .xml file shows one dialog and opens it
FAIL: a browser variable in the environment is not run
FAIL: every privleap action has its command in the package
FAIL: setup-dist ends normally when the action get-password-status-list does not exist
FAIL: setup-dist reports no error then
FAIL: a by-uuid root line keeps its other options and /boot is left alone
FAIL: an installer style fstab: only the root line gets x-systemd.growfs
FAIL: a root line with leading whitespace gets the option
FAIL: a second run does not add the option again
FAIL: all five transparency report links use https://
FAIL: no link of the page uses http://
FAIL: postinst reloads usr.bin.thunderbird
FAIL: postrm reloads usr.bin.thunderbird on purge
FAIL: postrm reloads usr.bin.thunderbird on remove
FAIL: the built postinst reloads usr.bin.thunderbird
FAIL: the built postrm reloads usr.bin.thunderbird
FAIL: the rule for /dev/shm/org.chromium.* has the owner qualifier
FAIL: the rule for /dev/shm/org.mozilla.ipc.* has the owner qualifier
FAIL: the rule for /run/**/**/dconf/ has the owner qualifier
FAIL: the rule for /run/**/**/dconf/** has the owner qualifier
```

</details>

<details><summary>Final result of verify.sh</summary>

```
ALL CHECKS PASSED
```

`verification.log` has the whole output. Run `verify.sh` with `REPOS_DIR` set to a directory that has a clone of each repository, as the script header says.

</details>

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Discovery of the problems | Gemini 4 Neon |
| Independent review of the patches, three rounds | Gemini 4 Neon |
| Checks of every finding, patches, harnesses and this page | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Gemini 4 Neon found the problems and reviewed the patches in three rounds, Claude Sonnet 5.5 wrote patches, harnesses and this page, and I checked none of it by hand.
