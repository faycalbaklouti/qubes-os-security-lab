BLOCKING: none

NON-BLOCKING:
- Smallest fix | Pass only the complete IPv4 packet returned by `Fragments.process` to NAT. The diff does only that and updates the required build checksum.
- State ownership | `ingest_public` processes the tunnel cache at `unikernel.ml:230` and passes complete packets to NAT at line 231. `ovpn_loop` retains the cache at lines 242–243. No duplicate processing or scheduling.
- Existing helpers | I searched the repository for `Fragments.process`, `Nat.of_ipv4`, `Option.bind` and test fixtures. `add_vif` already uses the same conversion at `unikernel.ml:132–133` with a separate client cache. No shared conversion helper or test fixture exists.
- Deletions | None. Keep `qubes-miragevpn.sha256:1`. Both `.github/workflows/docker.yml:26` and `.github/workflows/podman.yml:26` require the updated checksum. No new branches or guard-only tests.
- Scope | The fix applies to fragmented TCP, UDP and ICMP packets through the existing parser. No operators, defaults, public interfaces or existing tests change. I verified the checkout matches tree `24db84bbb48fc349623af4167d55e1b7b50f6aa4`. I did not rerun the build or live tests.

CHOICE: n/a

VERDICT: ship
