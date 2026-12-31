# Fixes for the MirageOS Qubes libraries and the SecureDrop Workstation

These patches fix bugs in four MirageOS unikernel and SecureDrop repositories found by a source audit. Each repository has its fix commits first and any added tests in commits of their own. Nothing here was pushed or posted.

## Scope

| Repository | Base commit | Commits | What it fixes |
|---|---|---|---|
| `mirage/mirage-net-xen` | `03d7ac1065c395f7a0e351ac5e2e0a64a0562d1c` | 3 | RX error statuses, page overruns, out of range MTU |
| `robur-coop/qubes-miragevpn` | `102878042f24c46479b418c4f2f0127b1fe9524d` | 3 | ARP address, empty secondary DNS, client restart |
| `mirage/mirage-qubes` | `9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15` | 6 | GUI messages, qrexec client calls, QubesDB commits |
| `freedomofpress/securedrop-client` | `72630be6f5c6b82df7a14c21273e08b33e7db009` | 5 | Reply deletion, onion origin, sd-devices MIME types |
| `freedomofpress/securedrop-workstation` | `b90226bb3940f013e70a38098f0d232d88851ebd` | 1 | Test fixture for the MIME types |
| `freedomofpress/securedrop-export` | `d917139929f137f0b122bdcdcefbb6cdb3420ae9` | 0 | Archived, consolidated into `securedrop-client` |
| `freedomofpress/securedrop-proxy` | `13a53a2f435f415f7c05691807c92526f6f919e8` | 0 | Archived, consolidated into `securedrop-client` |
| `freedomofpress/securedrop-log` | `7b169265165bfb9fab3a2a484a89317cc84fed6d` | 0 | Archived, consolidated into `securedrop-client` |

The three archived repositories now live in `securedrop-client`, so fixes for them are commits there. `trees.json` records every commit and tree hash. The commits are in `patches/` as `git format-patch` files.

## The fixes

**mirage-net-xen.** The receive ring status is a signed 16-bit value, but the frontend read it as unsigned. An error response (`-1`) became a 65535 byte packet and the frontend allocated that much. A response whose offset and size run past the 4096 byte page made the copy raise before the grant was ended, which leaked the page for good. Both now give an error response, which releases the grant and the page. A backend also trusted the MTU in the frontend directory, which the client qube writes. Values outside 68 to 9000 now fall back to 1500.

**qubes-miragevpn.** The ARP responder facing a client answered for the client's own address, so a client probing its address saw a duplicate. It now answers for the gateway address. An empty `/qubes-secondary-dns` made the unikernel fail at start, and now uses the primary resolver. A qube that restarted before its old interface disappeared blocked the loop that removes old clients, and no client could attach again. The new client now takes over the address.

**mirage-qubes.** Two GUI messages wrote their fields in another order than `qubes-gui-protocol.h` defines. A window title over 128 bytes raised. `Client_flow.write` with an empty string sent the empty DATA_STDIN message that closes stdin. The vchan of an outgoing qrexec call was never closed. Removing the rules of a qube in QubesDB dropped its committed rules, so another qube's commit released a waiter with an empty rule set. A 64 character QubesDB path left no room for the NUL.

**securedrop-client.** Deleting a reply that was not yet synced hit a foreign key error, and the code swallowed it. The reply stayed and went out on the next sync. Deleting it now cancels it. A queued reply that is already in `items` still gets its `item_deleted` event. `configure_onion_service.py` wrote a trailing slash from `SD_PROXY_ORIGIN` into the Tor authorization file. `mimeapps.list.sd-devices` now sends `.doc`, rar, djvu, avif, heic and heif files to a disposable qube. The workstation commit updates the matching test fixture.

## Not fixed here

- mirage-net-xen: the descriptor accounting for aggregated receive frames, and the backend shutdown that waits for a frontend which never closes.
- qubes-miragevpn: a client that stalls its handshake still blocks the others, and NAT state is not flushed when a client leaves. The uplink IPv6 stack, the ignored firewall rules, the DNS redirect for all ports and NAT source port 0 need a design decision.
- mirage-qubes: the notification service leaks its vchan on a version error, reading a QubesDB key does not see a local write, and the GUI protocol version is too old for the clipboard length field.
- securedrop: the switch that disables Tor and the `Host` header in the proxy, and the `udisksctl` output pattern in the export code. The 81 LibreOffice types and the `sd-app` MIME list need a decision on removing the viewers or listing every type.

<details>
<summary>Verification</summary>

`REPOS_DIR=<directory with a clone of each repository> ./verify.sh` rebuilds each branch from `patches/` with `git am --committer-date-is-author-date`, checks every commit and tree hash against `trees.json`, and runs each harness on the tree before the fix, which has to fail, and after it, which has to pass. The last run is in `verification.log` and ends with `ALL CHECKS PASSED`.

The OCaml harnesses build the unmodified `rX.ml`, `xenstore.ml`, `dB.ml`, `rExec.ml`, `formats.ml`, `dao.ml`, `vif.ml` and `clients.ml` against small stand-ins for Xen, vchan and the Mirage network stack. The stand-in for `Static_ipv4` binds the ARP responder to the stack address, as tcpip does. The TypeScript harness runs the unmodified database module of `securedrop-client` under bun on the schema of the tree, with SQLite from `bun:sqlite`. It deletes a reply that is not in `items` and a reply that is queued and already in `items`, the case of the existing `datastore.test.ts` test. The Python check runs the unmodified `configure_onion_service.py` and reads the MIME files of both repositories. The proxy test added to `securedrop-client` fails without the fix and passes with it.

Not run: `netif.ml` and `unikernel.ml` do not build here, nothing ran on a live Qubes OS system or in a booted unikernel, and the new `datastore.test.ts` test needs the Electron project's `node_modules`.

</details>

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Carbon |
| Patches, harnesses, `verify.sh` and this README | Claude Sonnet 5.5 |
| Two review rounds of the commits, harnesses and README | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and this README, and Gemini 4 Neon reviewed them in two rounds.
