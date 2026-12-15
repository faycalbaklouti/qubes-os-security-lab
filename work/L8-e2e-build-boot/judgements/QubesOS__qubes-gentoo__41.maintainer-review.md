# Maintainer-view pre-review: QubesOS/qubes-gentoo#41

Reviewer role: @fepitre (qubes-gentoo maintainer), bird's-eye pre-review per rule 7e.
Inputs (read-only, 12 Dec 2026): PR head `6a364048b8` (1 commit, signed, 0 comments/reviews), base
`release4.2` @ `b166e173`, full repo tree (90 entries), base and PR versions of
`eclass/qubes.eclass` and `.qubes-core-agent-linux.ebuild.0`, the package's signed `Manifest`,
upstream `qubes-core-agent-linux` tag `v4.2.38` (`ec0a9240`), upstream commit `367b4f3e`, and
current gentoo.git ebuilds for nftables, conntrack-tools and iproute2.

## Decision: request changes, do not post as is

The networking half fixes a real bug: with `USE="networking -network-manager"`, `install-netvm`
never runs, so `vif-route-qubes`, the firewall, antispoof and updates-proxy units are missing. With
those installed, `vif-route-qubes online` then fails on the missing `conntrack` binary. The eclass
half fixes a real tag-verification weakness (qubes-issues#11387), but only partly. A maintainer
would still send this back for four reasons:

1. **Two unrelated changes in one commit.** One is a source-verification fix in the eclass, used by
   every package. The other is a USE-flag and dependency fix in one ebuild. It's actually three:
   the `/etc/yum*` rm fix is a third unrelated change. Split into separate PRs, or at least separate
   commits. The eclass part should be its own PR so it can be reviewed on its own.
2. **The required dependency is missing.** `net-firewall/conntrack-tools` is the dependency that
   actually makes the NetVM work, and the PR doesn't add it.
3. **Issue-shaped extras that a maintainer would have to carry.** These are the `rm -rf` list of
   NetworkManager files, the `qubes-iptables` sed, and the `/usr/bin/env PATH=` wrapper. None is
   needed (details below).
4. **The eclass fix still allows a rollback** with a renamed signed tag object (details below).

## 1. Dependency lines for `.qubes-core-agent-linux.ebuild.0`

Exact block to use (keep the existing `RDEPEND="${DEPEND}"` style. Strictly these are runtime-only,
but changing that is a separate cleanup):

```
        networking? (
            sys-apps/ethtool
            sys-apps/iproute2
            sys-apps/net-tools
            net-firewall/conntrack-tools
            net-firewall/iptables
            net-firewall/nftables
            net-proxy/tinyproxy

            network-manager? (
                net-misc/networkmanager
            )
        )
```

| Atom | Verdict | Evidence (v4.2.38) |
|---|---|---|
| `net-firewall/conntrack-tools` | **Required, add** | `network/vif-route-qubes:55` `conntrack -D` inside `conntrack_purge`. Lines 213-215 `exit 1` if the purge fails, so the vif never comes online. `qubesagent/firewall.py:184,192` uses `conntrack -D` / `conntrack -L`. Upstream lists it in RPM `networking` (`Requires: conntrack-tools`), Debian (`conntrack`) and Arch (`conntrack-tools`). Gentoo ebuild is stable on amd64 (1.4.9) and installs `/usr/sbin/conntrack`. It's called through PATH, so the path is fine on 17.1 and 23.0. |
| `net-firewall/nftables` moved out of `network-manager?` | **Correct, keep** | `qubes-iptables` uses `IPTABLES=nft`. `firewall.py:main()` always uses `NftablesWorker`. `qubes-antispoof.service` runs `nft`. |
| `sys-apps/iproute2` | **Add (recommended, not strictly required)** | `setup-ip` and `vif-route-qubes` call `ip route` / `ip neighbour`. Upstream RPM (`iproute`), Debian and Arch all list it. It's already in `@system` (`profiles/default/linux/packages: *sys-apps/iproute2`), so it doesn't fix a breakage. Listing it explicitly matches upstream packaging and costs nothing. |
| `dev-python/python-daemon` | **Omit** | Upstream `367b4f3e` "Do not use python-daemon library" (touches `firewall.py`, `debian/control`, `rpm_spec`) removed it. `v4.2.38` `qubesagent/*.py` has no `import daemon`. The overlay only ships 4.2.37 and 4.2.38 symlinks, so nothing here needs it. At most, put one sentence in the PR body: "versions before 4.2.35 (e.g. the 2023 template's 4.2.26) also needed dev-python/python-daemon. Not relevant to the shipped 4.2.37/4.2.38." Don't add it to the ebuild. |
| `sys-apps/ethtool`, `sys-apps/net-tools`, `net-firewall/iptables` | **Leave as is in this PR** | v4.2.38 network scripts no longer call `ethtool`/`ifconfig`/`route`, and the firewall is nft-only, so these look unused now. Dropping them is a separate cleanup. Don't widen this PR. |

## 2. Path, script, eclass and Manifest issues in the diff

### `.qubes-core-agent-linux.ebuild.0`

- **Make `install-netvm` unconditional and drop the `rm -rf` NetworkManager list.** Upstream
  `install-netvm` depends on `install-networkmanager`. Debian's `install-deb` always installs it too.
  Those files are inert without NM:
  - `show-hide-nm-applet.sh` starts with `command -v nm-applet || exit 0`.
  - The dispatcher and `conf.d` files are only read by NM.
  - `qubes-fix-nm-conf.sh` is only run under `use network-manager`.

  The hand-written rm list is also incomplete. It leaves
  `/usr/lib/systemd/system/NetworkManager{,-wait-online}.service.d/` from
  `install-systemd-networking-dropins`, and it will drift with upstream. Smallest diff:
  replace `if use network-manager; then emake ... install-netvm; fi` with a plain
  `emake ${myopt} install-netvm`.
- **Drop the `network/qubes-iptables` sed.** Gentoo's nftables ebuild configures
  `--sbindir="${EPREFIX}"/sbin`, so `/sbin/nft` exists on 17.1 (split-usr). On 23.0 (merged-usr)
  `/sbin` is a symlink. Upstream's `[ ! -x "/sbin/$IPTABLES" ]` therefore already works on both
  profiles. The sed changes nothing except the code that maintainers have to read.
- **Simplify the `qubes-antispoof.service` sed.** It's needed: upstream hardcodes
  `ExecStart=/usr/sbin/nft`, which doesn't exist on 17.1 split-usr. Use the same style as the
  existing path seds, which resolves on both profiles:
  `sed -i 's:^ExecStart=/usr/sbin/nft :ExecStart=/sbin/nft :' vm-systemd/qubes-antispoof.service`.
  Don't use the `/usr/bin/env PATH=...` wrapper. The `#!/usr/sbin/nft -f` shebangs in
  `network/*.nft` don't matter, because the files are installed 0400 and only loaded with
  `nft -f`.
- **Existing seds still behave correctly** on v4.2.38. `s:/sbin/ip:/bin/ip:` only hits
  `30-qubes-external-ip`, and Gentoo iproute2 puts `ip` in `/bin`. No `/sbin/iptables` substring is
  left to be mangled.
- **The `pkg_postinst`/`pkg_prerm` enable/disable change is fine.** Adding `qubes-antispoof` is
  redundant with `75-qubes-vm.preset` (`enable qubes-antispoof.service`, which `configure_systemd 1`
  already applies) but consistent with the surrounding code. Keep it or drop it, either way.
- **The `/etc/yum*` cleanup is a real, separate bug.** The old line `${myopt} rm -r "$DESTDIR/..."`
  runs the word `DESTDIR=...` as a command (command not found, so it's a silent no-op), and
  `$DESTDIR` is unset there anyway. Move it to its own commit and use Gentoo style:
  `rm -r "${ED}"/etc/yum* "${ED}"/etc/dnf* "${ED}"/etc/init.d || die`.
  `rm -rf` without `|| die` hides future breakage.

### `eclass/qubes.eclass`

- **The fix is right, but incomplete.** Verifying `refs/tags/$1` itself instead of `git tag
  --points-at` is correct, and so is the isolated `GNUPGHOME`. The gap: `git verify-tag` checks
  the signature of the tag object, not the ref name. A remote can serve `refs/tags/v4.2.38` pointing
  at the genuine *signed* tag object of an older release (e.g. `v4.2.20`). That signature
  verifies, so the rollback still passes. Add both checks:
  - `[ "$(git cat-file tag "refs/tags/${t}" | sed -n 's/^tag //p;/^$/q')" = "${t}" ]`
  - `[ "$(git rev-parse HEAD)" = "$(git rev-parse "refs/tags/${t}^{commit}")" ]`

  Also verify `refs/tags/${t}` explicitly, so a branch with the same name can't shadow the tag.
- **9999 behaviour changed.** For `*9999`, `EGIT_COMMIT=HEAD`, so the new code always dies with
  "Tag HEAD not found". The old code passed when HEAD carried a signed tag. No 9999 symlink is
  shipped today, but the template supports it. Either handle it explicitly or say so in the commit
  message.
- **Temp keyring hygiene.** Use `"${T}"` (`mktemp -d "${T}/gnupg.XXXXXX"`) instead of the system tmp.
  Run `gpgconf --homedir "${tmp}" --kill all` before `rm -rf`. GnuPG 2.4 homedirs can start
  `keyboxd`/`gpg-agent`, and those keep running after their homedir is deleted.

### Manifest and symlink behaviour (merge mechanics)

- The overlay generates both shipped versions from one template.
  `qubes-core-agent-linux-4.2.37.ebuild` and `-4.2.38.ebuild` are both symlinks to
  `.qubes-core-agent-linux.ebuild.0`. The signed `Manifest` has `EBUILD ... 12796` for both. The
  PR's template is 13479 bytes, so **merging without a re-signed Manifest breaks `emerge` for both
  versions** with a digest verification failure.
  - A contributor can't sign. That's expected, and the PR body already notes it.
  - The body should say plainly that the Manifest must be regenerated and signed in the same push.
  - Eclasses aren't covered by package Manifests (`metadata/layout.conf` only has
    `masters = gentoo`), so the eclass change needs no Manifest work.
- Editing the template changes 4.2.37 and 4.2.38 in place with no revision bump. Existing
  installs won't pick up the new dependencies or units on `emerge -uDN @world` unless the user
  passes `--changed-deps`. Suggest the maintainer either adds a
  `qubes-core-agent-linux-4.2.38-r1.ebuild` symlink (and drops 4.2.37) when re-signing, or lands
  this together with the next version bump. That's the maintainer's call, so mention it in the body
  and don't add symlinks in the PR.

## What a revised PR should contain

1. **PR A (`eclass/qubes.eclass`, Fixes qubes-issues#11387):** verify `refs/tags/$1` plus the
   tag-name and HEAD checks, temp keyring under `${T}` with agent cleanup, and explicit 9999
   handling.
2. **PR B (`.qubes-core-agent-linux.ebuild.0`, `[bug:low]` or `[bug:mid]` per the priority judge):**
   - the dependency block above (`conntrack-tools`, `iproute2`, and `nftables` under `networking?`);
   - unconditional `install-netvm` under `networking`, with no rm list;
   - the antispoof `ExecStart` sed changed to `/sbin/nft`;
   - netvm service enable/disable no longer gated on `network-manager`;
   - a separate commit for the `/etc/yum*` cleanup.

   The body notes the Manifest re-sign and the revbump choice.
3. **End-to-end proof** for PR B before posting: the bare-metal 4.3.2 gentoo-minimal NetVM with
   `USE="networking -network-manager"`. Show `vif-route-qubes online` exiting 1 before the change
   (missing `conntrack`) and 0 after, with a downstream AppVM reaching the network. Also show
   `systemctl status qubes-antispoof qubes-firewall` active. Run this on both a 17.1 (split-usr)
   and a 23.0 (merged-usr) profile if both templates exist. Otherwise state which profile was
   tested.
