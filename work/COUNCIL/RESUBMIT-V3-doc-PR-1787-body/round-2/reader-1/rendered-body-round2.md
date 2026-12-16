A compromised client qube controls the requested port. Two firewall examples let it reach every local TCP service in the target qube. The user meant to open port 444, but dom0's qrexec policy allows every port between the qubes without a prompt. Users who copied either rule are affected if another service in the target qube listens on 127.0.0.1 or all addresses. I showed that a second service on port 8443, named in no rule, answered the client qube.

Examples 1 and 2 now allow only `+444` instead of `*` (every port). Example 3's `+445` rule now handles port 445 even below example 1's rule.

[collapsed: Testing and verification]

[collapsed: Page as written]

[collapsed: With this change]

[collapsed: Normal use with this change, port 444 under examples 1, 2 and 4]

Written with AI assistance: AI models found the problem, wrote the change and this text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.
