# Facts for the description of QubesOS/qubes-doc#1787

The pull request is open, has one commit (the diff you were given) and no review or comment. This text replaces its description completely. Title, unchanged: `Limit qubes.ConnectTCP examples to one port [sec:low]`.

Placement: V = visible text, T = the bold "Testing and verification" fold, F = plain folds below it, X = leave out. Write the proof link as the literal text `PROOF_URL`; it is replaced with the address later.

## What breaks (V)

1. Two examples on the firewall page let a compromised client qube reach every TCP service that listens on 127.0.0.1 in the target qube, not only the one on port 444. They are examples 1 and 2 of "Opening a single TCP port to other network-isolated qube": their policy rules use `*` as the argument, and `*` matches every port.
2. Who meets it: users who copied the policy rule of example 1 or example 2.

## Security grounds (V, before any code name)

3. Attacker: a compromised client qube (the page calls it `untrusted`). It controls its own qrexec calls, so it chooses the port it asks for (say "controls").
4. Boundary: the qrexec policy in dom0 between two qubes. The user meant to open port 444; with these rules dom0 allows every port, without a prompt.
5. Precondition: the user copied the rule, and the target qube runs another service that listens on 127.0.0.1 or on all addresses.
6. What was shown (say "I showed"): a second service on port 8443, named in no rule, answered the client qube.

## The change (V)

7. Examples 1 and 2 now allow only port 444 (`+444`), as example 3 allows only `+445`.
8. One clause at most, without qube names: this also lets the rule of example 3 handle port 445 when it stands below the rule of example 1. The qube names of that effect belong in the testing fold and the plain folds.

## How to word it

- Say what the page now does; don't write "This PR" or "This change".
- Keep each sentence under 30 words, with at most two code names.
- The first sentence names no file, command, option or other code.

## Testing and verification (T, three to five plain sentences)

9. Where: Qubes OS 4.3.2 on bare metal, three Fedora 44 app qubes with no net qube. The stock app qube listened on no 127.0.0.1 port, so the test started the services itself.
10. Before and after: with the page's rules, the service on port 8443 answered under example 1 and under example 2, and port 445 went to `mytcp-service`. With `+444`, dom0 refused port 8443 under both rules, and port 445 reached `mytcp-service-bis`. With the change reverted, port 8443 answered again.
11. Normal use: examples 1 to 4 work with the change, example 4 after a restart of the qube. The documentation builds the way Read the Docs builds it, with 0 warnings on main and with the change.
12. Not tested: Debian templates, and the `sys-gui-vnc` setup that the GUI domain page sends to this section.
13. Proof link: `PROOF_URL`.

## Plain folds with the decisive lines (F, one per run, below the testing fold)

14. In the log, the qubes and the policy file carry the page's names instead of the unique names they had on the test host; nothing else was changed. Say this once, in the first of these folds.
15. Quote each block exactly as given, and link the log under it.

Page as written (log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/logs/connecttcp.txt#L41-L114):

```
qubes.ConnectTCP * untrusted @default allow target=mytcp-service
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service

qubes.ConnectTCP * untrusted mytcp-service allow
--- [user@untrusted]$ qvm-connect-tcp 18443:mytcp-service:8443 ; curl http://localhost:18443/
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
    qrexec: qubes.ConnectTCP+8443: untrusted -> mytcp-service: allowed to mytcp-service

qubes.ConnectTCP * untrusted @default allow target=mytcp-service
qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
SERVICE-445 on mytcp-service (not the qube example 3 names for port 445)
```

With this change (log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/logs/connecttcp.txt#L116-L204):

```
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Request refused
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22

qubes.ConnectTCP +444 untrusted mytcp-service allow
--- [user@untrusted]$ qvm-connect-tcp 18443:mytcp-service:8443 ; curl http://localhost:18443/
Request refused
    qrexec: qubes.ConnectTCP+8443: untrusted -> mytcp-service: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22

qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
SERVICE-445 on mytcp-service-bis (the qube example 3 names for port 445)
```

Normal use with this change, port 444 under examples 1, 2 and 4 (log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/logs/connecttcp.txt#L116-L229):

```
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
--- [user@untrusted]$ qvm-connect-tcp 444:@default:444 ; curl http://localhost:444/
SERVICE-444 on mytcp-service (the service the page opens)

qubes.ConnectTCP +444 untrusted mytcp-service allow
--- [user@untrusted]$ qvm-connect-tcp 10444:mytcp-service:444 ; curl http://localhost:10444/
SERVICE-444 on mytcp-service (the service the page opens)

qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
--- [user@untrusted]$ systemctl is-active my-tcp-service.socket ; curl http://localhost:444/
active
SERVICE-444 on mytcp-service (the service the page opens)
```

## Reference lines

16. No issue exists for this, so there is no `Fixes` or `Related to` line.
17. Leave out the AI disclosure line; it is added after you.

## Leave out (X)

18. The history of the examples, earlier versions of this pull request, how the problem was found, the `r4.3` branch, package versions, test host details beyond the release, and any model or tool name.
