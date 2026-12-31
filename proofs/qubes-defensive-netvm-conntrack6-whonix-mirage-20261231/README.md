# Defensive patches: IPv6 conntrack teardown, netvm QubesDB state, Whonix timesync rules, Mirage client restart

Four small fixes for networking code in Qubes OS and Whonix. None crosses a Qubes isolation boundary. Each fixes stale or misordered state that an administrator or a restarting qube can trigger. The patches stay in this tracker and are not submitted upstream.

## What is fixed

| Repository | What breaks | Fix |
|---|---|---|
| `qubes-core-agent-linux` | `conntrack -L --family ipv6` prints all eight groups of an address, but the firewall rules hold it compressed. A new drop rule for a `dsthost` or `specialtarget=dns` never ends an established IPv6 flow, and an accept rule for it drops the flow. | `is_blocked()` compresses the connection address before it compares. |
| `qubes-core-admin` | Setting `netvm` to `None` on a running qube leaves its network entries in QubesDB. Moving it to a netvm without IPv6 leaves the two IPv6 entries. Resetting `ip6` does nothing, because the handler listens for `property-reset:ipv6`. | Refresh the entries when netvm becomes `None`, remove both IPv6 entries when there is no value, and use the event name `property-reset:ip6`. |
| `whonix-firewall` | In `timesync-fail-closed` mode the Tor internal ports are rejected only for `127.0.0.1` and `::1`. So `127.0.0.2` and the local IP address reach them through `oifname lo`. The accept rules for sdwdate, systemcheck and the control port filter proxy come after the rejects and after the `lo` accept, so systemcheck cannot reach its own SocksPort. | Accept the three users first, then reject the ports with `oifname lo`, in the gateway and the workstation script. |
| `qubes-mirage-firewall` | A restarted client can get the IP address of the old client. If it goes away while it waits in `add_client`, `remove_client` removes the old client's entry. The waiting task then registers the dead client later, or an assertion fails. | `remove_client` ignores a client that is not the registered one, and the dispatcher cancels the waiting task on cleanup. |

The patches are in `patches/<repository>/`. Fix commits and test commits are separate. `trees.json` lists the base commit and the patched tree of every repository.

## Not changed

The `setup-ip` script and the Mirage netvm-disconnect branch need no change. They already handle a missing entry, and now they receive one. The Mirage change has no test commit, because the repository has no unit tests, only an integration unikernel that needs a Qubes OS machine. The Whonix reject list does not grow: Tor's extra SocksPort range, TransPort and DnsPort stay a separate decision.

## How to check

    QUBES_REPOS_DIR=/path/to/checkouts ./verify.sh

The script clones each repository at the audited base commit and applies the patches. It compares the resulting trees with `trees.json`, then runs every test twice: the new tests on the base sources must fail, and with the fixes they must pass. `verification.log` is the output of one run. The Whonix suite runs in a chroot inside a private mount namespace and needs root. The helper scripts are in `harnesses/`.

## What was tested

- `qubes-core-agent-linux`: the 31 unit tests of the firewall module.
- `qubes-core-admin`: the netvm mixin tests with pytest, and `black -l80` on the changed files.
- `whonix-firewall`: the repository's own dry-run suite with the new assertions (103 checks), and `nft --check` of every generated ruleset. The committed rulesets in `test-output/new` equal the generated ones.
- `qubes-mirage-firewall`: the real `client_eth.ml` compiled with stand-ins for the Mirage-only modules, replaying a restart that reuses an IP address. The dispatcher change is only parsed, because no Mirage toolchain is installed here.

Nothing ran on a live Qubes OS system, on real Whonix machines or on a Mirage unikernel. The IPv6 conntrack format comes from the output documented in the original report, not from a live capture.

Written with AI assistance: Gemini 4 Neon found the bugs and reviewed the patches, and Claude Sonnet 5.5 wrote the patches, tests, harnesses and this page, without hand checks.
