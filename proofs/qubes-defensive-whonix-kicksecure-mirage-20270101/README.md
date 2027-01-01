# Seven small fixes for onion-grater, the Whonix firewall, Qubes-Whonix, security-misc and the Mirage firewall

These are seven reliability fixes in five repositories, in eight commits. `whonix-firewall` also gets a commit with a test. None of the fixes is presented as a security fix. The patch series are in `patches/`, and `verify.sh` rebuilds and checks every tree.

| Repository | Base | Head | Tree |
|---|---|---|---|
| `Whonix/onion-grater` | `347c8f0af8c7481c0ef534007ad7fddfabdb4491` | `e9d19d206989c5688285433ccf964b9c654fa9d6` | `b601170a2c5e26b2c9dda0ffd53ab3a2353e1d65` |
| `Whonix/whonix-firewall` | `919cbd6973baddadbe5de26a5b292d3c031c22db` | `d2bb90ac8dcb1c41159d304d09525fb86b0b1d05` | `71083d9559533381030b9920c4f9d4209db6b60e` |
| `Whonix/qubes-whonix` | `f4176a737239723554c20089e2cd3ddba7174264` | `cdb4378242ecaff95a723d6540bb25e114b5b315` | `45a60c3124d50bc3f2d2e35f6b72525c29eaa96b` |
| `Kicksecure/security-misc` | `3e4f1daed7ed948a8f8736bf43e70fae9c16368c` | `6ae8d13dae6fbb88fd294c2ce2aeb81004b0d507` | `09493a26154e83d6b33c9e80ad5850a3f768cb0b` |
| `mirage/qubes-mirage-firewall` | `6188bf46460ba53c27d2571d3a302d14c73def83` | `175f5a57bcdaffabe1e6d924f1bede5ff4f11374` | `60da6f769abb9c0101ecaa374f7d7c412299ebe3` |

## What each fix changes

**onion-grater**

- After Tor restarted, the session opened a new control connection but left the old one open. On disconnect the handler closed only its first connection, so the new one, its two `stem` threads and any onion service added on it stayed until `onion-grater` was restarted. The session now closes the connection it replaces, and the handler closes the session's current one.
- Tor events come from the `stem` event thread while replies come from the request thread, and both wrote to the same socket without a lock. An event could land between the lines of one answer. Each write now holds a per-session lock, and the four lines of the `PROTOCOLINFO` answer go out in one write.
- A request line that did not parse as a command, for example one that starts with a space, was logged and dropped without a reply. A client waiting for the answer hung, and a pipelining client stayed one reply behind. It now gets the same `510 Command filtered` reply as a filtered command.

**whonix-firewall**

- `enable-firewall` creates two failure marker files when the firewall fails, and nothing removed them. After the configuration was fixed and the service restarted, the firewall still looked failed until the next boot. It now removes both files after a good load. A separate commit adds a test for this to `tests/`.

**qubes-whonix**

- `network-proxy-setup` runs with `errexit`. A missing `/qubes-netvm-gateway` key ended the script before its own check for an empty value. An empty IPv6 gateway key became the address `/128`. Then `ifconfig` failed before `eth1` came up, and Tor could not bind to it. Both reads are now tolerant, and `/128` is added only to a non-empty address.

**security-misc**

- `remount-secure` judged a folder by the options of every mount stacked on it. A hardened mount underneath hid an unhardened mount on top, and the folder was never remounted. It now uses the last line, the mount in effect, as `audit_mount_options` already does.

**qubes-mirage-firewall**

- `My_dns.send_recv` reserves a UDP port and registers a reply waiter, and released both with a map that does not run on cancellation. Each client that disconnected during a `dsthost=` lookup left one port and one waiter behind. The release now runs in `Lwt.finalize`.

## How it was checked

| Evidence | What ran | What it shows |
|---|---|---|
| Three arms per fix | Each fix has a test that fails on the base, passes with the fix, and fails again with the fix reverted | The tests exercise the changed lines |
| Normal use | Tests for unchanged behaviour: a filtered and an allowed command through `onion-grater`, both addresses in `network-proxy-setup`, an already hardened mount, an answered and a timed-out DNS request | They pass on the base and on the patched tree |
| Shell tests | The scripts run on copies whose fixed paths point into a scratch directory, with stand-ins for `nft`, `mount`, `findmnt`, `ifconfig`, `ip` and `qubesdb-read` | Nothing is loaded, mounted or configured |
| `onion-grater` tests | The session and handler run against a stand-in Tor controller and a socket pair | Seven tests, all passing on the patched tree |
| Mirage test | The real `my_dns.ml` is compiled with stand-in modules for the DNS library, the NAT table and the Mirage clock and random source | A cancelled request keeps its port on the base and frees it with the fix |
| Lint | `shellcheck` and `bash -n` on the changed shell scripts, a compile of `onion-grater`, a parse of `my_dns.ml` | No new `shellcheck` findings |

Everything ran on plain Linux with Python 3.12.3, bash 5.2, `pytest` 7.4 and OCaml 4.14.1. Each commit has the author and committer `faycalbaklouti`, equal dates, no trailers, and `git diff --check` reports nothing.

To check it yourself, run this with clones of the five repositories in one directory:

```sh
REPOS_DIR=<directory> bash verify.sh
```

The script exits 2 on a setup error and otherwise ends with `ALL CHECKS PASSED`. `verification.log` is the log of the run behind these results.

## What was not tested

- Nothing ran on Qubes OS or Whonix. No package was built, and no real Tor, `nftables` ruleset, `QubesDB` or mount was used.
- The Mirage firewall was not built. The Mirage libraries are not installed here, so only `my_dns.ml` was compiled, against stand-ins, and the result is not a unikernel test. `ocamlformat` was not run either.
- The `onion-grater` project keeps its tests in a separate repository, so that patch series has no test commit. The tests are in `harnesses/`.
- The other three repositories have no test suite for these files, so their tests are in `harnesses/` too.
- The firewall test calls a safe delete tool that `verify.sh` replaces with plain `rm`.

## Left out

The audit reported fifteen items, and some of them repeat earlier work, are wrong, or need a decision first. Here is what was dropped and why.

- Earlier submissions already cover the `HS_DESC` events and the control-character patterns. They also cover the per-client onion isolation and the IPv6 firewall rules.
- The same goes for the lockdown transaction, the NAT port randomness and the address-boundary fixes in `replace-ips`.
- The claim that any local user can force a power-off with a forged uevent is wrong. We sent one as the user `nobody` and got a permission error. Only a process with network administration rights can send it, so the code stays as it is.
- The `emerg-shutdown` FIFO hang-up can only be caused by root, so it is not changed.
- The systemd and AppArmor changes for the two Whonix services cannot be checked without running those services, so they are not changed.
- The connection-tracking flush needs a design decision. So do the reload path, the remote-support listener, the updates-proxy ordering and the `apt` matching. The IPv6 prefix handling in `replace-ips` needs a real Whonix system. None of them is changed.
- The `fm-shim` symlink swap is out of scope in the project's own notes, so it is not changed. The USBGuard group and the `permission-hardener` directory mode are configuration choices.
- Four Mirage items are not changed, because each needs a Qubes system to test. They are the uplink restart deadlock with stale NAT entries, the client loop that waits for slow DNS lookups, and the fragment and frame-size handling. The fourth is the ARP answer for every address, which a release note calls intended.

<details><summary>Commits</summary>

`Whonix/onion-grater`

- `d21af507a35e1f0c95362a7a00d72586279f94ac` onion-grater: close the tor controller a reconnect replaces
- `394b058ddde01f914dae976e3423c43a06d73b7b` onion-grater: write replies and events under one lock
- `e9d19d206989c5688285433ccf964b9c654fa9d6` onion-grater: answer request lines that are not a command

`Whonix/whonix-firewall`

- `f1b42320288f2d19122b4b483b70f8bb57c4aaff` enable-firewall: clear the failure markers after a good load
- `d2bb90ac8dcb1c41159d304d09525fb86b0b1d05` tests: cover the failure markers of enable-firewall

`Whonix/qubes-whonix`

- `cdb4378242ecaff95a723d6540bb25e114b5b315` network-proxy-setup: cope with missing or empty gateway keys

`Kicksecure/security-misc`

- `6ae8d13dae6fbb88fd294c2ce2aeb81004b0d507` remount-secure: judge an overmounted folder by its top mount

`mirage/qubes-mirage-firewall`

- `175f5a57bcdaffabe1e6d924f1bede5ff4f11374` my_dns: free the reserved port when a request is cancelled

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Carbon |
| Patches, tests, harnesses and this text | Claude Sonnet 5.5 and Claude Sonnet 5.6 |
| Review of the patches | None in this bundle |

</details>

Written with AI assistance: Gemini 4 Carbon found the bugs, and Claude Sonnet 5.5 and 5.6 wrote the patches, tests and this text, with no step checked by hand.
