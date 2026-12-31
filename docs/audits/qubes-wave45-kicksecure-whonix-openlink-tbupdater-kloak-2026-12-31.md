# Wave 45: Kicksecure and Whonix packages for links, desktop tools, updates, time and keystroke timing

This wave audited 22 Kicksecure and Whonix repositories for Qubes OS 4.3.2. It found no break of Qubes OS core, and it published 26 tracker-only commits in 16 repositories in two verified proof bundles. We submitted nothing upstream.

Bundle 1 covers the link confirmation dialog, the brightness and live mode tools, the first boot wizard and two AppArmor profiles. Bundle 2 covers the Tor Browser updater, the system check, the clock tools, the keystroke anonymizer and two build tools.

## Scope

Two audit tracks read the code and checked each finding against the code, the tools it runs with and generated data.

| Audit track | Repositories audited | Findings reported | Repositories with commits |
|---|---|---|---|
| Link confirmation, desktop config, AppArmor profiles, setup wizard and welcome pages | 14 | 7 | 8 |
| System check, time sanity check, Tor Browser updater, `sdwdate`, `kloak` and build tools | 8 | 17 | 8 |

Six repositories have no commit: the HexChat AppArmor profile, the serial console package, the network config package, the base files package, the system metadata package and the Whonix welcome page. The audit found nothing in them that was both new and real.

None of the 24 findings meets the bar for a Qubes OS security bulletin. The audit tracks rated 11 of them as security problems outside the bar, because the impact of each stays inside one machine or one qube. The other 13 are reliability or hardening problems. A repository without a commit is not proven clean, and a repository with a commit can still have open findings (see the last table).

## Bundle 1: open-link-confirmation, desktop-config-dist, setup-dist and five more

| Repository | Commits | Fixes |
|---|---|---|
| `Kicksecure/desktop-config-dist` | 6 | The brightness percentage goes to the root handler over stdin, and `/run/backlight-tool-dist` is gone. `livecheck` decodes only a backslash with three octal digits, and it escapes mount paths before it shows them. The brightness tool uses PyQt6. `livecheck` names the argument it does not know, and its D-Bus service starts in GUI mode. |
| `Kicksecure/open-link-confirmation` | 4 | A local HTML or XML file opens in a browser and no longer starts the script again. Every `file:` URI counts as a file, and its path is decoded. The started application gets the locale of the caller. The environment generator is linked for the systemd user manager. |
| `Kicksecure/tb-default-browser` | 1 | `whichbrowser` starts with an empty `browser` variable. |
| `Kicksecure/setup-dist` | 2 | Two privleap actions with deleted scripts are removed, and the password notice is skipped when its action is missing. |
| `Kicksecure/initializer-dist` | 1 | `75_growfs` adds `x-systemd.growfs` to the root line only. |
| `Kicksecure/kicksecure-welcome-page` | 1 | The transparency report link uses `https://`. |
| `Kicksecure/apparmor-profile-torbrowser` | 1 | Four rules for shared memory and dconf have the owner qualifier. |
| `Kicksecure/apparmor-profile-thunderbird` | 1 | A postinst and a postrm reload the profile. |

Proof bundle: [qubes-defensive-kicksecure-openlink-desktop-apparmor-20261231](../../proofs/qubes-defensive-kicksecure-openlink-desktop-apparmor-20261231/README.md), also as a [folder at commit 074bdef](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/074bdef7d142b531b47d2a8df9806eccedd20ac1/proofs/qubes-defensive-kicksecure-openlink-desktop-apparmor-20261231). It holds 17 commits in 8 repositories. `trees.json` lists 14 repositories, and 6 of them have no commit.

Opening a local HTML or XML file with `xdg-open` made the confirmation script start itself again and again. It showed dozens of dialogs in the check and never opened the file. The brightness tool let any local user plant a symlink in a directory that everyone could write to, and the root handler printed the value behind the link in an error message. Some fixes change behaviour. A `file:` URI in capital letters, or with a query, now asks for confirmation like any other file. A drive named `Backup 20260512` no longer stops the mount watcher of `livecheck`. The Thunderbird package reloads its profile on install and removal, which it did not before.

## Bundle 2: tb-updater, systemcheck, sdwdate, kloak and four more

| Repository | Commits | Fixes |
|---|---|---|
| `Kicksecure/tb-updater` | 1 | `version-validator` rejects output of `version-parser` that is not a regular file, so the 20 byte limit applies to the file it reads. The error branches name the real file. |
| `Kicksecure/systemcheck` | 1 | `check_tor_running` refuses a symlink at `/run/tor/tor.pid`, reads at most 32 bytes and accepts only a positive number. |
| `Kicksecure/timesanitycheck` | 1 | The AppArmor profile includes its local file only if that file exists. |
| `Kicksecure/sdwdate` | 1 | A `MAX_FAILURE_RATIO` that is not between 0 and 1 falls back to 0.34. |
| `Kicksecure/sdwdate-gui` | 1 | The client clears its last sent Tor status before it sends, so a reconnect sends it again. |
| `Whonix/kloak` | 2 | `device_supports_sensitive_events` sets `errno`, so its warning no longer ends in `Success`. The `~memfd_create` rule has its own `SystemCallFilter=` line, so systemd applies it. |
| `Kicksecure/genmkfile` | 1 | `version-bump-calculate` carries only from a part that equals 9, so `1.10` stays in `1.x`. |
| `Kicksecure/anon-shared-build-apt-sources-tpo` | 1 | `tpo_keys_add` no longer leaves `set -x` on. |

Proof bundle: [qubes-defensive-kicksecure-tbupdater-systemcheck-sdwdate-kloak-20261231](../../proofs/qubes-defensive-kicksecure-tbupdater-systemcheck-sdwdate-kloak-20261231/README.md), also as a [folder at commit 7c446c1](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7c446c17e83f2c1a5ac8ec75d83d32e3203a919f/proofs/qubes-defensive-kicksecure-tbupdater-systemcheck-sdwdate-kloak-20261231). It holds 9 commits in 8 repositories, one problem per commit.

In the checks, a symlink made the Tor check leak the content of a file through an error message, and pid `0` made it report Tor as running. The version bump script turned version `1.10` into `2.0`, because it carried from any part that was 9 or more. For the old unit, `systemd-analyze verify` printed `System call ~memfd_create is not known, ignoring`. The stricter `kloak` unit can change what a running `kloak` may do, and that was not run.

## Verification

Each bundle has a `verify.sh` that applies the series to clean clones and compares every commit and tree with the recorded hashes. It runs each check on the base tree, where the expected ones must fail, and again on the patched tree, where all must pass. The Bundle 1 log ends with `ALL CHECKS PASSED`. The Bundle 2 README says a passing run ends its log the same way, and that its log comes from such a run.

| Bundle | Check | Result |
|---|---|---|
| 1 | The real scripts of `desktop-config-dist`, `open-link-confirmation`, `setup-dist` and `initializer-dist` run in private mount namespaces. They use two users, fixture files and stand-ins for the dialogs and `leaprun`. `tb-default-browser` runs `whichbrowser` with a stand-in `torbrowser` first in `PATH`. `livecheck` and the brightness tool run with PyQt6 6.12 on the offscreen platform. `apparmor_parser` 4.0 compiles the Tor Browser profile. The Thunderbird `postinst` and `postrm` run in a private mount namespace with stand-ins for `aa-status` and `apparmor_parser`. `dpkg-buildpackage` builds `setup-dist`, and its payload is unpacked with `dpkg-deb -x`. It also builds `apparmor-profile-thunderbird`, and its control scripts are read with `dpkg-deb -e`. | The checks listed in `expected-base-failures.txt` fail on the base commits and pass with the fixes. |
| 2 | The changed scripts and Python modules run in a scratch directory. The AppArmor parser and systemd read the changed profile and unit. The `kloak` source is compiled with warnings as errors and the address and undefined behavior sanitizers, and only the `libevdev` device call is replaced. | Each check fails on the current upstream code and passes with its patch. |

Nothing ran on a Qubes OS system, in a Kicksecure or Whonix 18 qube, on a live ISO or in a Whonix gateway. Bundle 1 did not run a real `privleapd`, Tor Browser, `qubes.OpenInVM`, a systemd user manager or a Thunderbird install. No AppArmor profile was loaded into a kernel. Bundle 2 replaced two libraries and the network socket of `sdwdate-gui` with stand-ins and did not run a Wayland session. No package was installed. The repositories keep their own tests elsewhere, so the bundles add none to them.

## Observations without a patch

| Repository | Left unpatched | Why |
|---|---|---|
| `desktop-config-dist` | The `kanshi.service` user unit names two system targets. | The intended target is unclear. |
| `open-link-confirmation` | Several arguments are joined into one string. | No caller passes more than one. |
| `setup-dist`, `initializer-dist` | `setup-dist-noninteractive` calls a program that refuses root, and `75_setup-wizard-dist` has none of the guards of its neighbours. | No caller of the first was found, and the second may be intended. |
| AppArmor profiles | The Tor Browser profile allows `/dev/vboxuser rw`, and the Thunderbird profile allows `/dev/xen/privcmd` and `/dev/xen/xenbus`. | A VirtualBox guest and split GPG in a qube could not be tested. |
| `tb-updater` | Root sets up the Wayland socket inside a directory that the updater user owns, and updater processes are not killed before the result is published. A DispVM sets the owner of `/var/cache/tb-binary` recursively on a file system that allows execution, which bypasses the `noexec` hardening. A signed version file is not compared with the requested version, so a downgrade passes. Other browser wrappers lose their selector under `sudo`, and `--onion` drops the HTTPS requirement. | Not part of this series. |
| `systemcheck` | The log checker reads its config without an owner check. The AppArmor profile allows `/tmp/**`. Several checks report OK when they could not run. | Not part of this series. |
| `sdwdate`, `sdwdate-gui` | `sdwdate` can store an uncorrected clock as its replay floor. The root qrexec service of `sdwdate-gui` is a symlink into a directory the user can write. `ConnectCheck` can wait forever, and one failed call disables the client until a reboot. | Not part of this series. |
| `kloak` | A timeout in `find_wl_compositor` lets `kloak` run without keystroke obfuscation. Frame tracking goes stale when a monitor is resized. Its AppArmor profiles fail to load without their local files. | Not part of this series. |
| `genmkfile`, `anon-shared-build-apt-sources-tpo`, `timesanitycheck` | A colliding tag skips the tag check, the push cache uses the fetch URL, and `cp` drops the executable bit of a `dh-exec` file. A bundled Tor key is never refreshed on systems without the keyring package. `MINIMUM_UNIXTIME` is not validated. | Not part of this series. |

## Result

No exploit was run against Qubes OS and no Qubes OS security impact is claimed. The two tracks found no break of Qubes OS core, and each commit is a functional or hardening fix.

Three packages sit on cross-qube interfaces: the confirmation dialog behind `qubes.OpenInVM`, the Tor Browser updater and the gateway client `sdwdate-gui`. They were tested only in local harnesses, and the findings without a patch are in the last table.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in Bundle 1 repositories | Gemini 4 Neon |
| Bug finding in Bundle 2 repositories | Gemini 4 Carbon and Gemini 4 Neon |
| Patches, harnesses, bundle texts and this report | Claude Sonnet 5.5 |
| Review of Bundle 1, three rounds | Gemini 4 Neon |
| Review of Bundle 2, three rounds | Gemini 4 Neon |
| Review of this report, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and this report, and Gemini 4 Neon reviewed them, with no hand checks.
