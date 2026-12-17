Fixes the issues reported in #15. With any opt-in profile enabled (Bisq, Cwtch, Haveno or OnionShare), a workstation can subscribe to `HS_DESC` and see the onion services that other workstations on the same gateway publish or look up. The second commit passes those events on only for the client's own onions.

A remote client now gets `HS_DESC` events only for services it added with `ADD_ONION`, plus lookup events (`REQUESTED`, `RECEIVED`, `FAILED`, `HS_DESC_CONTENT`) for addresses it asked for with an `HSFETCH` that Tor accepted (last 1000 per client). That is what Bisq 2, Haveno and OnionShare wait for. Tor can send the first event just before onion-grater reads its reply, so while a client's `ADD_ONION` or `HSFETCH` is in flight, an unmatched event for that client is held for at most 1 second and checked again. Local clients and `--complain` are unchanged. The default profile allows neither `HS_DESC` nor `HSFETCH` and isn't affected.

The first commit groups pattern regexes so a top-level `|` can't bypass the `$` anchor, keeps `DEL_ONION` and `GETINFO onions/current` per client, turns `SETCONF DisableNetwork=1` into a no-op so one workstation can't take Tor offline for the others, and fixes two `onion-grater-merger` bugs.

### Tested

End to end on a real Whonix <version> gateway (official signed KVM image, tor <version>) with two Whonix 18 workstations on its internal network, A and B, using stem 1.8.2 against the gateway's control port. "Before" is this PR's first commit (`9a658c5`), "after" adds the second commit (tested as `2e04319`, pushed re-signed as `aecec28` with the same tree). A only subscribed to `HS_DESC`. The whole sequence ran twice with the same results.

| Case | Before: what A saw | After: what A saw |
|---|---|---|
| `40_bisq`: B adds an onion, then looks up one existing and one non-existent onion | 39 events (16 `UPLOAD`, 16 `UPLOADED`, `RECEIVED`, 6 `FAILED`) | nothing; B still got all of its own events |
| `40_onionshare`: B publishes with stem's `await_publication=True`, as OnionShare does | 32 events about B's onion | nothing; B's publish completed in 3.5 s |
| B visits an onion over SOCKS that A never looked up | `RECEIVED` for it | nothing |
| `--complain` with `40_bisq` | 39 events | 39 events (unchanged) |
| Browsing from A and B | `IsTor: true`, HTTP 200 | `IsTor: true`, HTTP 200 |

`onion-grater-tests` (96/96) and `onion-grater-tests-e2e` (15/15) pass on this branch in a container. They don't cover event filtering.

### Known limit

A workstation still sees later lookup events for an address it looked up itself, including lookups by other workstations. With the default profile merged with an opt-in one, it can send one accepted `HSFETCH X`, then `SIGNAL NEWNYM` (allowed to every workstation; it empties Tor's descriptor cache), and see `HS_DESC RECEIVED X` when another workstation later visits X. So a compromised workstation can still check whether others on the gateway visit up to 1000 addresses it chose. Filtering on the address can't close this, because Tor doesn't say which client caused a lookup. The run reproduces it (last fold). Such a client also sees a rejected descriptor upload, because Tor reports it in the same `FAILED` format as a failed lookup.

### Not tested

Qubes-Whonix wasn't tested. onion-grater identifies a client by its source address in both setups and runs the same code path. The first commit is only covered indirectly: `ADD_ONION`, `HSFETCH`, `DEL_ONION`, profile merging and browsing worked in every case. Real Bisq, Haveno, Cwtch and OnionShare apps weren't run; the clients send the same control commands. Tor answered every command well within the 1 second hold, so a slower reply wasn't exercised.

Full traces of both runs, the shipped-package and `--complain` runs, onion-grater journals, unit logs, versions and scripts: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f1a904bf38f27ebc394bcacf7667a48cc064119a/proofs/Whonix__onion-grater__16/README.md)

<details><summary>40_bisq: what A and B saw, before and after (run 2)</summary>

Long event lines cut after the address.

```
# before: gateway runs 9a658c5, profile 40_bisq
B: ADD_ONION NEW:ED25519-V3 Port=9999,10000 -> 250-ServiceID=nhcf4rbasfe2yzvu47th36u7qla3jjulklhtf77vi7hpa3lq45p725qd
B: HSFETCH duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad -> 250 OK
B: HSFETCH am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid -> 250 OK

A: subscribed to HS_DESC
A: 39 HS_DESC events received
  10.287s  650 HS_DESC UPLOAD nhcf4rbasfe2yzvu47th36u7qla3jjulklhtf77vi7hpa3lq45p725qd UNKNOWN ...
  [... 15 more UPLOAD lines ...]
  11.670s  650 HS_DESC UPLOADED nhcf4rbasfe2yzvu47th36u7qla3jjulklhtf77vi7hpa3lq45p725qd UNKNOWN redacted
  [... 15 more UPLOADED lines ...]
  14.882s  650 HS_DESC RECEIVED duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad NO_AUTH redacted redacted
  16.368s  650 HS_DESC FAILED am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid redacted redacted redacted REASON=NOT_FOUND
  [... 5 more FAILED lines ...]

# after: gateway runs 9a658c5 + this fix, profile 40_bisq
B: ADD_ONION NEW:ED25519-V3 Port=9999,10000 -> 250-ServiceID=xbdds66jg6gmjai4hvbztd22rdb7madnym44zi63did57cabfwhesuyd
B: own UPLOADED seen: True
B: HSFETCH duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad -> 250 OK
B: HSFETCH duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad result event: RECEIVED
B: HSFETCH am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid -> 250 OK
B: HSFETCH am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid result event: FAILED
B: DEL_ONION xbdds66jg6gmjai4hvbztd22rdb7madnym44zi63did57cabfwhesuyd -> 250 OK
(B received 16 UPLOAD, 16 UPLOADED, 1 RECEIVED and 4 FAILED events for its own onion and lookups)

A: subscribed to HS_DESC
A: 0 HS_DESC events received
```

</details>

<details><summary>40_onionshare: OnionShare-style publish, before and after (run 2)</summary>

```
# before: gateway runs 9a658c5, profile 40_onionshare
$ python3 og_client.py share 10.152.152.10 B.json   # stem create_ephemeral_hidden_service(..., await_publication=True)
B: await_publication completed after 3.6s, service h3yc6xtnxvdqdcydac3jnwy3mjqda57nmdfrt4f73f5lzmi4pfa34oad

A: subscribed to HS_DESC
A: 32 HS_DESC events received
   8.518s  650 HS_DESC CREATED h3yc6xtnxvdqdcydac3jnwy3mjqda57nmdfrt4f73f5lzmi4pfa34oad redacted redacted redacted
  10.523s  650 HS_DESC UPLOAD h3yc6xtnxvdqdcydac3jnwy3mjqda57nmdfrt4f73f5lzmi4pfa34oad UNKNOWN redacted redacted
  [... 30 more CREATED, UPLOAD and UPLOADED lines for the same onion ...]

# after: gateway runs 9a658c5 + this fix, profile 40_onionshare
$ python3 og_client.py share 10.152.152.10 B.json
B: await_publication completed after 3.5s, service ur6l7jby4ikhilojov6fknmp5h5t3qzdbu72ripier342iafpx3nfxad
(B received 2 CREATED, 16 UPLOAD and 16 UPLOADED events for its own onion)

A: subscribed to HS_DESC
A: 0 HS_DESC events received
```

</details>

<details><summary>Known limit: HSFETCH + SIGNAL NEWNYM, after the fix (run 2)</summary>

```
# gateway runs 9a658c5 + this fix, profile 40_bisq merged with 30_whonix-default
# workstation A
A: subscribed to HS_DESC
A: HSFETCH duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad -> 250 OK
A: SIGNAL NEWNYM -> 250 OK

# workstation B, over its Tor SOCKS port
$ curl -sS -m 150 -o /dev/null http://2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid.onion/    # A never looked this one up
$ curl -sS -m 150 -o /dev/null https://duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad.onion/   # after A's HSFETCH + NEWNYM

# every HS_DESC event A received
  21.031s  650 HS_DESC RECEIVED duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad NO_AUTH redacted redacted
  39.017s  650 HS_DESC RECEIVED duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad NO_AUTH redacted redacted
```

The first `RECEIVED` is A's own `HSFETCH`; the second comes from B's visit after `SIGNAL NEWNYM`. B's visit to `2gzyxa5i...` produced no event for A. Before the fix, A also got `HS_DESC RECEIVED 2gzyxa5i...` for the onion it never looked up.

</details>

Fixes #15

Written with AI assistance.
