A compromised client qube controls the requested port. Two firewall examples let it reach every local TCP service in the target qube. The user meant to open port 444, but dom0's qrexec policy allows every port between the qubes without a prompt. Users who copied either rule are affected if another service in the target qube listens on 127.0.0.1 or all addresses. I showed that a second service on port 8443, named in no rule, answered the client qube.

Examples 1 and 2 now allow only `+444` instead of `*` (every port). Example 3's `+445` rule now handles port 445 even below example 1's rule.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare metal with Qubes OS 4.3.2, three Fedora 44 app qubes and no net qube (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2530edd2810898cd30a7c179ca32d3a36972600d/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port/README.md). Under examples 1 and 2, the service I started on port 8443 answered, and port 445 went to `mytcp-service`. With `+444`, dom0 refused port 8443 under both rules, port 445 reached `mytcp-service-bis`, and reverting the change made port 8443 answer again. Examples 1 to 4 work (4 after a qube restart), and the Read the Docs build gave 0 warnings before and after. I didn't test Debian templates or the `sys-gui-vnc` setup linked here from the GUI domain page.

</details>

<details><summary>Page as written</summary>

The log replaces only the qubes' and policy file's unique test names with the page's names.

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

Written with AI assistance: AI models found the problem, wrote the change and this text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.
