# Fixes for the bridge-device, qubes-tunnel, split-git and SecureDrop keyring packages

An audit of five Qubes contrib repositories found six problems. All six are real bugs, and this bundle fixes them in 23 commits. Checks that fail on the base commit and pass with the fix cover each one.

| Repository | Branch | Commits |
| --- | --- | --- |
| `fepitre/qubes-core-admin-addon-bridge-device` | `devel20260416` | 6 |
| `fepitre/qubes-core-agent-linux-addon-bridge-device` | `devel20260416` | 7 |
| `QubesOS-contrib/qubes-tunnel` | `master` | 4 |
| `QubesOS-contrib/qubes-app-split-git` | `master` | 3 |
| `QubesOS-contrib/securedrop-workstation-keyring` | `main` | 3 |

None of the repositories has a unit test suite for the changed code, so the checks are harnesses in `harnesses/`. `verify.sh` runs them on every commit.

## What the fixes change

### qubes-core-admin-addon-bridge-device

The code is the rewrite in the open pull request `QubesOS-contrib/qubes-core-admin-addon-bridge-device#3`.

- A bridge in `ask-to-attach` mode was attached when the qube started, without a question. `domain-spawn` now attaches only the other modes. `domain-start` asks with the dialog that block devices use and attaches on a yes.
- A bridge that the backend does not publish was attached anyway. An example is `virbr0` of dom0, which dom0 does not put in QubesDB. `device-pre-attach` now refuses such a device and spawn skips it. Device lookup takes only names that match `name_re`.
- The `required` mode is in the README, but the class did not allow it. It is allowed now. A missing backend qube, or a bridge that does not appear within 120 seconds, stops the start with `QubesVMError`. This includes bridges of dom0, which were never waited for.
- `check_ip` took IPv6 addresses and also checked the netmask. IP options are now IPv4 only, the netmask is four decimal numbers, and a MAC uses colons only. An address needs a netmask and the reverse, and a gateway needs both. Nothing reaches QubesDB before the options are checked.
- A bridge of dom0 never showed as attached, because `generate_bridge_xml` leaves out the `backenddomain` element for it. A missing element now means dom0. `domain-qdb-create` keys its data by backend and port, so two backends with a `br0` no longer share one entry.
- A bridge had the interface `b******` of a block device, because `DeviceInterface` takes the class code from the first letter of the device class. Denying the interfaces of block devices also denied bridges. The bridge now has the unknown interface `?******`. A code of its own needs a change in qubes-core-admin.

### qubes-core-agent-linux-addon-bridge-device

The code is the rewrite in the open pull request `QubesOS-contrib/qubes-core-agent-linux-addon-bridge-device#3`.

- `harden-bridge` runs in strict mode, so one failed step stops it with an error.
- `publish-bridge` hardens a bridge before it publishes it. If that fails, it removes the entry, prints an error and does not publish. The boot-time call for all bridges exits non-zero when one failed.
- ICMPv6 router solicitations, advertisements and redirects are matched with `meta l4proto`, so an extension header no longer hides them. Frames with an 802.1Q or 802.1ad tag are dropped, and neighbour discovery and DHCPv6 are rate limited like ARP and DHCP.
- The rule against routing between bridges matched only names that start with `br-`. It now uses a set that holds every bridge `harden-bridge` handled.
- Both packages now depend on nftables and iproute (iproute2 on Debian), which `harden-bridge` calls.
- A `pre-up.d` hook runs `harden-bridge` before NetworkManager brings a bridge up. NetworkManager waits for it, and a failure stops the activation.
- The Debian package moves to debhelper compat 13, so `qubes-publish-bridges.service` is enabled.

### qubes-tunnel

- The WireGuard drop-in now filters the four hook options (PreUp, PostUp, PreDown and PostDown), SaveConfig and Table. wg-quick runs the hooks as root. It matches option names without regard to case, so the filter in `qtunnel-setup` ignores case too.
- The firewall script also drops input from the WireGuard interface. wg-quick names it `qtunnel`, after the config file.
- `set_dns()` passes every DNS server of wg-quick to `qtunnel-connect`, not only the first. The unit writes the dollar sign as `$$`, because systemd expands a single one.
- The RPM `%preun` stops and disables the service only when the last version is removed. On upgrade it ran after the new `%post` and left the service disabled.

### qubes-app-split-git

- `verify_tag()` rejects anything but white space after `-----END PGP SIGNATURE-----`. gpgv accepts it, but it changes the object id.
- `git.Fetch` takes only a SHA-1 or SHA-256 object id. It passed any revision to `git cat-file`, such as `refs/heads/dev:file`. It also accepts an input without a trailing newline, which is what `git-remote-qrexec` sends. Before, `read` failed on it and `set -e` ended the script.
- A tag must be a tag object. `list()` fetches and verifies the tag and compares the commit it signs with the one the remote listed. This costs one more qrexec call for each listed tag.

### securedrop-workstation-keyring

- `%posttrans` purges the old key and imports the new one in one timer, in that order. Two timers fire together, and with an unchanged key name the purge could remove the new key.
- `make prepare` names its output file with `-O`. Without it wget keeps an old file and saves the download as `.1`.
- `check-signing-key-expiry.py` and `keys.yml` read each key with the machine-readable output of gpg. A key passes when its primary key is neither expired nor revoked and a valid signing key or subkey is left, which for the script must also last more than 180 days. Before, the script looked only at the primary key, and the workflow did not see revoked keys. Expired and revoked subkeys that were rotated out do not fail a key: `sd-qubes-builder/91B3D67D8758449546256E7EFC72AA838C444B47.asc` has six of them and passes.

## Scope

- All five packages are opt-in. The fixes for the two bridge repositories apply to the open rewrites, not to `master`. According to the audit, qubes-tunnel and qubes-app-split-git are listed for R4.3 but not published yet, and the keyring is in the R4.3 contrib repository.
- I ran the harnesses on a plain Linux host with the real nft, gpg, gpgv, rpmbuild, dpkg-buildpackage and systemd. I did not install the packages on a Qubes OS dom0 or in a template.
- The bridge filters were checked by compiling the rules with `nft -c --debug=netlink` and by running `harden-bridge` in a private network namespace. No VLAN or router advertisement frames were sent.
- The admin extension ran against the device classes of qubes-core-admin with mock domains, QubesDB and libvirt. The confirmation dialog is a stub.
- `sq` is not installed here, so the key script ran with a sample of its output. The new gpg part ran on real keys. The shipped key expires on 2027-05-24, which is inside the 180 days the script requires, so the script already fails on it. I did not change that. The primary keys of `sd-qubes-builder/0F786C3435E961244B69B9EC07AD35D378D10BA0.asc` and `sd-qubes-builder/A05ACE4F7E0BCA9BAD8D42F4ACFE4353173015EA.asc` are expired, so `keys.yml` fails on them before and after these commits. The other three keys of `sd-qubes-builder` pass.
- I read the case-insensitive option parsing and the hook execution of wg-quick in its source and did not run it.
- Behaviour changes: VLAN tagged frames from a frontend qube are dropped. An `ask-to-attach` bridge is attached after the qube started. A bridge of dom0 that is not published delays the start by up to 120 seconds, like other backends.
- The admin and agent diffs are the largest, with 158 and 63 changed lines. Each fixes several independent problems, one commit per problem.
- Left out: the admin extension has no `device-pre-assign` check, because qubes-core-admin adds the assignment before it fires that event. `git.Fetch` still serves any object by its id. The keyring Makefile does not pin the Qubes master key.

## Commits and trees

Every commit is by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and has no Co-authored-by or Signed-off-by trailer. The patches apply in order with `git am --committer-date-is-author-date`, under that identity, to the base commit. They give back the commits and trees that trees.json lists after each of them, and the committer date of every commit is its author date. The head commit and head tree are those after the last patch.

| Repository | Base commit | Head commit | Head tree |
| --- | --- | --- | --- |
| `fepitre/qubes-core-admin-addon-bridge-device` | `a8a630a738bfa6687bbd3336f233c8e7212a1abc` | `842dd2462f8b67be9931a0fe32de54f5878e6f34` | `bab1b9640c8ddf0c7972c54e5b9a4b49a931267a` |
| `fepitre/qubes-core-agent-linux-addon-bridge-device` | `6b43280884e442c1c8a0414ad340f9381ee6c9a6` | `c69542fa07e66753020bf642d4d253e35c4c597b` | `94d0cccf03c861d360d583955de7279fda8f4091` |
| `QubesOS-contrib/qubes-tunnel` | `30854921e7d44b871a92f2c17bc90616a7a47956` | `d7b07f3c6197801a5ee18a507d7b9279a56c76fa` | `d3f049d3db825c7e813eec64149d09c4bb3843a8` |
| `QubesOS-contrib/qubes-app-split-git` | `12fd1451d5270a25bedafd1e7edff749fb1c796c` | `7c9060d9eb3e603a6c347d1c89f8613a8635101b` | `eb508694b520a1effec6f0396caf8d7f56046fec` |
| `QubesOS-contrib/securedrop-workstation-keyring` | `2652d2fc9b2999c8efebcff2c18707fe9f55f1b9` | `53d20dc71fd23897b4385c0ba3f4a4af4870ee56` | `5a8781d90cc43b7a03ef5c4486151985a11f178b` |

<details><summary>Cases that fail on the base commits</summary>

```
qubes-core-admin-addon-bridge-device: base: 24 cases fail, 13 pass, as expected
    ask-to-attach: 0 bridge attached at spawn
    ask-to-attach: the bridge is not attached when the user refuses
    ask-to-attach: the user is asked once and the bridge is attached after confirming
    ask-to-attach: the user is not asked about a bridge that is not published
    assign: the required mode is accepted for a bridge
    check_ip: an IPv6 address is refused
    check_mac: hyphens, mixed separators and a trailing newline are refused
    check_netmask: a netmask is accepted
    check_netmask: a prefix length and a host mask are refused
    check_netmask: an address that is not a netmask is refused
    device-pre-attach: a gateway without an address is refused with QubesValueError, writing nothing
    device-pre-attach: a netmask without an address is refused with QubesValueError, writing nothing
    device-pre-attach: an IPv6 address and netmask is refused with QubesValueError, writing nothing
    device-pre-attach: an UnknownDevice is refused
    device-pre-attach: an address without a netmask is refused with QubesValueError, writing nothing
    domain-qdb-create: both bridges named br0 get their addresses
    interfaces: a bridge does not have the interface of a block device
    interfaces: denying block devices does not match a bridge
    interfaces: the encoding of a bridge is not read back as a block device
    list-attached: a bridge of dom0 (no backenddomain element) is listed with its backend
    required: a backend qube that does not exist stops the start
    required: a bridge that dom0 does not publish stops the start
    required: a bridge that never appears stops the start
    spawn: an assigned bridge that dom0 does not publish is not attached
qubes-core-agent-linux-addon-bridge-device: base: 18 cases fail, 6 pass, as expected
    deb: network-manager ships the pre-up.d hook
    deb: the package depends on nftables and iproute2
    deb: the systemd package enables qubes-publish-bridges.service
    harden-bridge: DHCPv6 is rate limited
    harden-bridge: ICMPv6 rules match the upper protocol, not the first header
    harden-bridge: VLAN tagged frames (802.1Q and 802.1ad) are dropped
    harden-bridge: a failed ip command makes it exit non-zero
    harden-bridge: br-dev, lan0 and dmz0 are all in the forward set
    harden-bridge: nothing is set up after a failed ip command
    harden-bridge: router redirects (137) are dropped with RS and RA
    harden-bridge: the forward rule does not match the name prefix br-
    make install: harden-bridge is linked into pre-up.d
    publish-bridge: --all exits non-zero when a bridge was not hardened
    publish-bridge: when hardening fails on an up event, lan0 is not published
    publish-bridge: when hardening fails, lan0 is not published
    publish-bridge: when hardening is missing, lan0 is not published
    rpm: network-manager ships the pre-up.d hook
    rpm: the package requires nftables and iproute
qubes-tunnel: base: 7 cases fail, 6 pass, as expected
    10_wg.example: PostUp is removed from the config
    10_wg.example: PreUp, PreDown, PostDown, SaveConfig and Table are removed from the config
    10_wg.example: postup in lower case is removed from the config
    10_wg.example: set_dns() passes every DNS server of wg-quick
    rpm %preun on upgrade: the service stays enabled
    tunnel-restrict-firewall: ip6tables drops input from qtunnel
    tunnel-restrict-firewall: iptables drops input from qtunnel
qubes-app-split-git: base: 12 cases fail, 8 pass, as expected
    fetch: a commit that holds the content of a signed tag is refused
    fetch: a signed tag and its commit are stored
    git.Fetch: a branch name is refused
    git.Fetch: a file of a private branch is refused
    git.Fetch: a short id is refused
    git.Fetch: a staged file is refused
    git.Fetch: an id in upper case is refused
    git.Fetch: an id without a newline gives the tag
    list: a commit that the tag does not name is refused
    verify_tag: a signed tag followed by a second signature block is rejected
    verify_tag: a signed tag followed by other data is rejected
    verify_tag: a tag without the end of the signature is rejected
securedrop-workstation-keyring: base: 12 cases fail, 8 pass, as expected
    check-signing-key-expiry.py: expired subkey is rejected
    check-signing-key-expiry.py: revoked key is rejected
    check-signing-key-expiry.py: revoked subkey is rejected
    check-signing-key-expiry.py: rotated key whose valid signing subkey expires within 180 days is rejected
    check-signing-key-expiry.py: subkey that expires within 180 days is rejected
    keys.yml: a revoked key is rejected
    keys.yml: a revoked subkey is rejected
    keys.yml: an expired subkey is rejected
    make prepare: no numbered copy is left
    make prepare: the second download replaces the keys file
    upgrade: one timer runs the purge and the import
    upgrade: the key is installed afterwards
```

</details>

<details><summary>Result with all patches</summary>

```
qubes-core-admin-addon-bridge-device: after patch 6 (do not give a bridge the interface of a block device): 0 cases fail, 37 pass, as expected
qubes-core-agent-linux-addon-bridge-device: after patch 7 (enable qubes-publish-bridges.service in the debian package): 0 cases fail, 24 pass, as expected
qubes-tunnel: after patch 4 (keep qubes-tunnel.service enabled on upgrade): 0 cases fail, 13 pass, as expected
qubes-app-split-git: after patch 3 (check the tag object before listing or fetching it): 0 cases fail, 20 pass, as expected
securedrop-workstation-keyring: after patch 3 (check subkeys and revocation of the signing key): 0 cases fail, 20 pass, as expected
qubes-core-admin-addon-bridge-device: head tree bab1b9640c8ddf0c7972c54e5b9a4b49a931267a
qubes-core-admin-addon-bridge-device: git format-patch gives back the files in patches/ byte for byte
qubes-core-agent-linux-addon-bridge-device: head tree 94d0cccf03c861d360d583955de7279fda8f4091
qubes-core-agent-linux-addon-bridge-device: git format-patch gives back the files in patches/ byte for byte
qubes-tunnel: head tree d3f049d3db825c7e813eec64149d09c4bb3843a8
qubes-tunnel: git format-patch gives back the files in patches/ byte for byte
qubes-app-split-git: head tree eb508694b520a1effec6f0396caf8d7f56046fec
qubes-app-split-git: git format-patch gives back the files in patches/ byte for byte
securedrop-workstation-keyring: head tree 5a8781d90cc43b7a03ef5c4486151985a11f178b
securedrop-workstation-keyring: git format-patch gives back the files in patches/ byte for byte
ad: qubesbridgedevice/__init__.py compiles
ad: black -l 80 is clean
ad: pylint rates 10.00/10
ag: bash -n on both scripts
ag: shellcheck is clean
tn: sh -n and bash -n
shellcheck -s sh qtunnel-setup tunnel-restrict-firewall: 19 findings before, 19 after
sg: git-remote-qrexec compiles, git.Fetch passes sh -n
sg: shellcheck of git.Fetch is clean
kr: check-signing-key-expiry.py compiles
kr: rpmspec parses the spec
ALL CHECKS PASSED
```

</details>

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Discovery of the problems | Gemini 4 Neon |
| Patches, harnesses and this page, and checks of every finding | Claude Sonnet 5.5 |
| Review of the patches, harnesses and this page, three rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon found the problems and reviewed the patches, harnesses and this page in three rounds, Claude Sonnet 5.5 wrote them and checked every finding, and none of it was checked by hand.
