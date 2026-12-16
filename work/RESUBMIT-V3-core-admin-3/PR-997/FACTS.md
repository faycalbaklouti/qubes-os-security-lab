# Facts for the description of QubesOS/qubes-core-admin#997

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 16 Dec 2026, after the shape round said `ship` for the final tree 0a3e698a (one commit on main a9419362, four added lines in `qubes-rpc-policy/90-default.policy`). Sources: the final diff, the published live test of this commit (LIVE_URL) and this lane's CI runs (PROOF_URL).

Placement: V visible, T in the bold Testing and verification fold, F in a plain fold below it, X leave out.

Title (unchanged): `Deny qubes.ConnectUDP by default like qubes.ConnectTCP [feat:mid]`

## What breaks (V, first)

1. With the UDP forwarding service of QubesOS/qubes-core-agent-linux#703 installed, a wildcard `allow` rule in a policy file that comes after the default one lets one qube reach another qube's UDP ports.
2. The same wildcard doesn't open TCP forwarding: the default policy denies `qubes.ConnectTCP` between qubes with an explicit line, and has no such line for `qubes.ConnectUDP`. A call that matches no rule is already refused.

## Change (V)

3. Add the same deny for `qubes.ConnectUDP`, below the `qubes.ConnectTCP` block, with a one-line warning and an example in the form of that block.
4. Behaviour change (one clause): an administrator's rule for the service has to be in a policy file numbered below 90, as for `qubes.ConnectTCP`, and a later allow or ask rule for the service no longer matches between qubes.
5. This makes no security claim: nobody has the service before #703 is installed, and the access needs an administrator's matching allow rule.

## Testing and verification (T: exactly these five short sentences, in this order, close to this wording; no semicolons)

6. I tested it on bare-metal Qubes OS 4.3.2 with qubes-core-dom0 4.3.53 rebuilt with the same four lines, and the guest packages of #703 in the test qubes.
7. A late wildcard allow was answered with the signed 4.3.53 package, refused with the rebuilt one and answered again with the signed package reinstalled.
8. The rule from the new example, in a file numbered below 90, was answered in all three runs, and so was `qvm-connect-tcp`.
9. The policy decision depends only on the service name, which #703's current head still uses, and qrexec's own policy parser gives the same three answers.
10. The repository has no unit tests for default policy lines, the commit passes its test and lint commands as main does, and the logs are on the [live test page](LIVE_URL) and the [CI page](PROOF_URL).

LIVE_URL = https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13df56b31d1a276b37c2f84d8f671a3e16030b96/proofs/QubesOS__qubes-core-admin__997-revision/README.md
PROOF_URL stays as the literal word PROOF_URL; the publisher replaces it.

## Decisive lines (F: one plain fold each, verbatim)

11. Fold "Signed qubes-core-dom0 4.3.53, late wildcard allow in 95-test-wildcard.policy":

```text
### 2: late wildcard, 95-test-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-14T18:03:23Z]
$ qvm-connect-udp 1053:server:53
DNS www.qubes-os.org -> answer, id ok A 192.0.2.80
DNS example.org -> answer, id ok A 192.0.2.80
```

12. Fold "4.3.53 rebuilt with this commit, the same rule":

```text
### 2: late wildcard, 95-test-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-14T18:04:20Z]
$ qvm-connect-udp 1053:server:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to server:53
Request refused
```

## Trailer (last lines, in this order)

13. `Related to QubesOS/qubes-issues#11335`
14. `For: https://github.com/QubesOS/qubes-core-agent-linux/pull/703`
15. Don't write an AI disclosure or a model list; the disclosure sentence is added after the text is written.

## Leave out (X)

- The PR's history: the earlier seven-line head with its extra dom0 line, the earlier run, the gist.
- 200 of 200 queries, port 5353, the package comparison, `rpm -V` output (all on the live test page).
- The council rounds and the options that weren't taken.
- Lab, host, lane and model names; qube names other than `client` and `server`.
