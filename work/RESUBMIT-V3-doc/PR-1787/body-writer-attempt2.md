A compromised client qube chooses the port in its own qrexec calls. With the policy rules of examples 1 and 2 in "Opening a single TCP port to other network-isolated qube", dom0 lets it reach any local TCP service in the target qube without a prompt, not only the one on port 444. In my test, a second service on port 8443 answered the client qube, even though no rule names that port. This affects users who copied either rule and whose target qube runs another service that listens on 127.0.0.1 or on all addresses. Both rules use `*` as the argument, and `*` matches every port.

This PR limits examples 1 and 2 to `+444`, the same way example 3 limits its rule to `+445`. This also lets the rule of example 3 handle port 445 when it stands below the rule of example 1.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 on bare metal with three Fedora 44 app qubes and no net qube, and I started the services myself because the stock app qube listens on no 127.0.0.1 port. With the page's rules, port 8443 answered under examples 1 and 2, and port 445 went to `mytcp-service` instead of `mytcp-service-bis`. With `+444`, dom0 refused port 8443 under both rules and port 445 reached `mytcp-service-bis`, and when I reverted the change, port 8443 answered again. Examples 1 to 4 work with the change (example 4 after a restart of the qube), and the documentation builds the way Read the Docs builds it, with 0 warnings on main and with the change. I didn't test Debian templates or the `sys-gui-vnc` setup that the GUI domain page sends to this section; the logs are at PROOF_URL.

</details>

<details><summary>Page as written</summary>

In the logs, the qubes and the policy file carry the page's names instead of the unique names they had on the test host. Nothing else was changed.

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

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/logs/connecttcp.txt#L41-L114

</details>

<details><summary>With this change</summary>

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

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/logs/connecttcp.txt#L116-L204

</details>

<details><summary>Normal use with this change, port 444 under examples 1, 2 and 4</summary>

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

Log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71b4844d6b5029299209658444f018d230fa3763/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/logs/connecttcp.txt#L116-L229

</details>
