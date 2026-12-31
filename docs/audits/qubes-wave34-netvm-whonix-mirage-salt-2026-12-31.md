# Wave 34: networking, Whonix, Mirage and dom0 Salt

This wave audited how networking, firewall, Whonix, Mirage and dom0 Salt code work together across nine Qubes OS, Whonix and Mirage repositories. It found no break of a Qubes security boundary that qualifies for a bulletin, and it published 26 defensive commits in two proof bundles that stay in this tracker.

Each bug below needs a restarting qube, an administrator action or a dom0 admin running a state. None was reported upstream, and no pull request is open.

## Bundle 1: netvm, conntrack, Whonix and Mirage

[Bundle page](../../proofs/qubes-defensive-netvm-conntrack6-whonix-mirage-20261231/README.md). It holds 10 commits in 4 repositories.

| Repository | Commits | What breaks | Fix |
|---|---:|---|---|
| `qubes-core-admin` | 4 | A running qube with `netvm` set to `None` keeps its network entries in QubesDB. Resetting `ip6` does nothing. | Refresh the entries, drop unused IPv6 entries, and listen for `property-reset:ip6`. |
| `qubes-core-agent-linux` | 2 | The firewall compares a compressed IPv6 address with the long form from `conntrack`. Established flows then survive a new drop rule. | Compress the connection address before the comparison. |
| `whonix-firewall` | 3 | In fail-closed timesync mode, the Tor ports are rejected only for two loopback addresses. The accept rules come too late. | Accept the three users first, then reject the ports on `lo`. |
| `qubes-mirage-firewall` | 1 | A restarted client that reuses an IP address can remove the new entry or trip an assertion. | Ignore a client that is not registered, and cancel the waiting task. |

## Bundle 2: dom0 Salt modules

[Bundle page](../../proofs/qubes-defensive-dom0-salt-qvm-update-guivm-topjinja-20261231/README.md). It holds 16 commits in 5 repositories.

| Repository | Commits | What breaks | Fix |
|---|---:|---|---|
| `qubes-mgmt-salt` | 3 | The management disposable loses `nodegroups`. A dangling link breaks the copy of `/srv`. A comment-only top file crashes `top.jinja`. | Keep `nodegroups`, clean the staging directory, and skip comment-only files. |
| `qubes-mgmt-salt-base` | 2 | The `pci_devs` grain raises `IndexError` for a PCI device without interfaces. | Skip such devices. |
| `qubes-mgmt-salt-dom0-qvm` | 6 | `qvm.template_install` puts `--repoid` in the wrong place. `qvm.run`, `qvm.prefs` and `qvm.create` mishandle arguments and devices. | Fix the argument order, quoting and device handling. |
| `qubes-mgmt-salt-dom0-update` | 2 | A failed cache clean exits 0, so the update goes on with stale metadata. | Make the failure visible to Salt. |
| `qubes-mgmt-salt-dom0-virtual-machines` | 3 | `sys-gui-vnc` never gets its pillar. An empty dom0 password sets a known hash. | Add the pillar, quote the hash, and reject an empty password. |

## How it was checked

Each bundle has a script that applies the patches and compares the trees with the recorded ones. Every new test fails on the base sources and passes with the fix.

All tests ran on a build host. Nothing ran on a live Qubes OS system, on real Whonix machines or on a Mirage unikernel.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the bugs | Gemini 4 Neon and Gemini 4 Carbon |
| Patches, tests, harnesses and pages | Claude Sonnet 5.5 |
| Review of the patches | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and docs, and Gemini 4 Neon reviewed them, without hand checks.
