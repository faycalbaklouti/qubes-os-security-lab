# Defensive fixes for five Whonix repositories

This directory has 33 patches for five Whonix repositories: onion-grater, anon-gw-anonymizer-config, anon-ws-disable-stacked-tor, uwt and qubes-whonix. They fix 13 problems that a code audit found, and each patch is one commit. None of it has been sent upstream. The repositories have no test suite, so the directory `harnesses/` has programs that run the real scripts. For every repository the checks fail on the base commit and pass with the patches.

The worst problem is in onion-grater. A Workstation can put a NUL byte into an ADD_ONION line, and tor then creates an onion service that points at an address the Workstation chose, not at the Workstation. It works when an administrator has turned on the Bisq profile. The harness shows it with a real tor.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| onion-grater | A NUL byte ends a control line for tor but not for the rules of onion-grater, so `40_bisq.yml` lets a client choose the target of its onion service. A non-ASCII byte ends the session with a traceback | Answer `510 Command filtered` to any line with a byte outside printable ASCII and tab |
| onion-grater | The ADD_ONION rules of the example profiles take keys and ports as `\S+`, which also matches commas, colons and control bytes | Match the key type, base64 keys, base32 client keys and one to five digit ports |
| onion-grater | `40_bisq.yml` sends the HsDir, the descriptor ID and HSDIR_INDEX of an upload to the client | Redact them as the other profiles do |
| onion-grater | One Workstation can delete the detached onion service of another through `DEL_ONION` in `40_cwtch.yml` | Remember which client address added each detached service and filter `DEL_ONION` from other addresses |
| onion-grater | A profile with `tor-browser-mode` loses the mode for every client outside the Tails network and keeps the circuit and stream rules | Suppress CIRC and STREAM events and filter `GETINFO circuit-status` when the mode is switched off |
| onion-grater | `onion-grater-merger` knows only the old key names, so a `hosts` override joins the default `*`, and `/etc` wins over `/usr/local/etc`. `40_haveno.yml` has an unredacted SOCKS rule | Use `hosts`, `apparmor-profiles` and `users`, read `/usr/local/etc` first, drop the rule |
| onion-grater | A lower-case command ends the session with `NoRewriteMatch`. A name set in a profile is replaced by the file name. Two matching filters raise `TypeError` | Build the prefix from the command as sent, test for the `name` key, join the names |
| onion-grater | Every client opens a connection to tor, also one without a filter, and the number of connections has no limit. `40_onionshare.yml` sends text without a status code | Close a client without a filter before tor, allow 128 connections and 32 per address, use an empty replacement |
| anon-gw-anonymizer-config | `anon-auth-autogen` on Qubes points the onion service at the gateway itself | Require `ip=<workstation-ip>` on Qubes |
| anon-gw-anonymizer-config | Onion authentication keys and their folders are readable by other users until a later `chmod` | Set umask 077, make the folders 0700, install the client key with mode 0600 |
| anon-gw-anonymizer-config | `anon-gw-leaktest` leaves `cap_net_raw` and `cap_net_admin` on `dumpcap` | Restore the old capabilities, or remove them, in the exit function |
| anon-gw-anonymizer-config | The AppArmor profile of Tor lets Tor write `/etc/torrc.d/*` and `/usr/local/etc/torrc.d/*` | Allow `r` only |
| anon-gw-anonymizer-config | `anon-verify` parses two empty paths and prints errors. `torrc-parser` follows `%include` in a comment and leaves a temporary file | Parse the defaults torrc and `/etc/tor/torrc`, match `%include` at the start of a line, remove the file on exit |
| anon-ws-disable-stacked-tor | The unit runs `state-files` as root in folders that `debian-tor` owns, so a symlink there makes root overwrite and chmod any file | Run it as `debian-tor`, let systemd create the folders, write the cookies with `install` |
| anon-ws-disable-stacked-tor | The dummy tor reads commented directives, stops on a missing `DataDirectory` or `CookieAuthFile`, and passes unchecked ports to socat | Read the first uncommented directive, skip empty values, accept only ports from 1 to 65535 |
| anon-ws-disable-stacked-tor | `/usr/sbin/tor.anondist` drops its arguments. The unit generator reads `/usr/local/etc` of the build host | Pass `"$@"`, read `usr/local/etc` below the package root |
| uwt | `curl.anondist` misses attached option values such as `-xHOST`, runs unproxied when the probe of the Tor proxy fails, and takes `no_proxy=*` | Match the attached forms, stop at the end-of-options marker, exit with an error, drop `*` |
| uwt | `dnf-3.anondist` misses a setopt with the setting in the next word, other proxy settings and a config file, and also runs unproxied when the probe fails | Detect them and exit with an error. `UWT_ALLOW_NO_STREAM_ISOLATION=1` restores the old behavior |
| uwt | `uwt_settings_show` prints a syntax error for a per-application override. `time_privacy` fails on an option without a value or on a word that is no command, and races on its counter files | Declare the arrays, check the value, drop the lookup, hold `flock` |
| qubes-whonix | `qvm-sync-clock.anondist` is installed but not displaced | Add it to `debian/qubes-whonix.displace` |
| qubes-whonix | `replace-ips` rewrites the `.anondist.base` file of a package, and on a Workstation its two passes can replace the new Workstation address with the new Gateway address | Edit only the `.anondist` file and replace both addresses in one pass |
| qubes-whonix | The trigger watches an old path of `simple_ping.py`. `qubes.SetDateTime.anondist` reads an unbounded line and stops on a last line without newline | Watch the path that `replace-ips` edits, read at most 64 printable characters |

## Checks

Run `REPOS_DIR=/path/to/repos ./verify.sh` as root. It clones each repository at its base commit, runs the harness, applies the patches and runs the harness again. It also checks the tree hash of `trees.json`, the one author and the absence of trailers, and that every script still parses after each commit. `verification.log` has the output of one run.

| Repository | Patches | Checks | Failed before | Failed after |
|---|---|---|---|---|
| onion-grater | 11 | 30 | 23 | 0 |
| anon-gw-anonymizer-config | 6 | 23 | 15 | 0 |
| anon-ws-disable-stacked-tor | 4 | 16 | 14 | 0 |
| uwt | 7 | 22 | 16 | 0 |
| qubes-whonix | 5 | 10 | 6 | 0 |

The onion-grater harness starts a real tor without network, a relay that records what onion-grater sends to tor, and the real onion-grater with the real Bisq profile. All of it runs in a network namespace of its own. These lines are the decisive ones.

```
before:
info: reply to the NUL byte line: '250-ServiceID=...'
info: onions/current after it: 1 onion service(s)
info: ADD_ONION line onion-grater sent to tor: b'ADD_ONION NEW:ED25519-V3 Port=81,198.51.100.77:8888\x00,10.137.0.15:9999'
after:
info: reply to the NUL byte line: '510 Command filtered'
info: onions/current after it: 0 onion service(s)
info: ADD_ONION line onion-grater sent to tor: None
```

The plain `ADD_ONION NEW:ED25519-V3 Port=81,9999` still creates one onion service. onion-grater rewrites its target to the address of the client, here `10.137.0.15`.

## Earlier work and overlap

Whonix/onion-grater has our pull requests 14 and 16, and 16 belongs to issue 15. The change of pull request 14 is already in the base commit, because `respond()` there writes the line and its `\r\n` in one call, so nothing here touches it. Pull request 16 restricts HS_DESC events. This series applies on top of it, and it applies on top of this series. Git 3-way merge (`git merge` or `git am -3`) merges both cleanly without a conflict in either order. The harness passes on the tree with both. Our tracker advisories 34 and 49 noted NUL byte truncation only for `40_wahay.yml` with `Flags=DiscardPK`. They did not find the target rewrite bypass of `40_bisq.yml`, which the first onion-grater patch closes for every profile.

Whonix/qubes-whonix has our pull request 11, which belongs to issue 10. It makes replace-ips open files below the home folder without following a symlink. It applies on top of this series and this series applies on top of it, with no conflict. The series changes the same function, and git merges both without a conflict in either order.

## What changes for users

- A client without a matching onion-grater filter gets its connection closed. It used to get an empty filter and a connection to tor.
- ADD_ONION rules accept only the key types `ED25519-V3` and `BEST`, so a profile that relied on an old key type needs a new rule.
- `curl` and `dnf` of uwt exit with an error when the Tor proxy does not answer. `UWT_ALLOW_NO_STREAM_ISOLATION=1` brings back the old behavior.
- `anon-auth-autogen` on Qubes exits with an error until `ip=` is set.
- The AppArmor profile of Tor on a gateway no longer lets Tor write the torrc.d folders.

## Left out on purpose

- The postinst of anon-gw-anonymizer-config adds the account `user` to the group `debian-tor`, which gives it the control port. Nyx needs that, so removing it is a design decision.
- The generated socket proxy units of anon-ws-disable-stacked-tor still run as root. A `DynamicUser` needs a test with the listening sockets.
- onion-grater still reads the YAML profiles on every connection and has no idle timeout.
- The guard for Templates in `qvm-sync-clock.anondist` stays commented out. With the displace entry the script now runs on every Whonix VM, so the maintainers should decide whether an AppVM may set its clock from it.
- `dnf-3.anondist` does not look at `no_proxy`.

## Not checked

The checks ran on one Linux host, not on Qubes or in a Whonix VM. No unit ran under systemd, so the unit settings for the two folders are read from the file, and the harness runs `state-files` as an unprivileged user. No AppArmor profile was loaded, no package was built and no onion service was reached through the Tor network, because tor had no network. The relay shows that tor accepted the line with the chosen address, and tor reads the text before the NUL byte as the target.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the problems | Gemini 4 Neon |
| Patches, harnesses, this page and all checks | Claude Sonnet 5.5 |
| Cross-family review of the patches, harnesses, shapes and this page | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon found the problems, Claude Sonnet 5.5 wrote and checked the fixes and page, Gemini 4 Carbon reviewed them, nothing by hand.
