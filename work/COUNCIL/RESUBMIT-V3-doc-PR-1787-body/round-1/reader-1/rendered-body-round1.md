A compromised client qube controls which port it requests. Two examples on the firewall page let it reach every local TCP service in the target qube. The user meant to open port 444, but dom0's qrexec policy allows every port between the qubes without a prompt. This affects users who copied either rule and run another service in the target qube on 127.0.0.1 or all addresses. I showed that a second service on port 8443, named in no rule, answered the client qube.

Examples 1 and 2 use `*`, which matches every port. Both examples now allow only `+444`, as example 3 allows only `+445`. Example 3 now handles port 445 even when its rule follows example 1's.

[collapsed: Testing and verification]

[collapsed: Page as written]

[collapsed: With this change]

[collapsed: Normal use with this change, port 444 under examples 1, 2 and 4]

Written with AI assistance: AI models found the problem, wrote the change and this description, and ran the tests on Qubes OS 4.3.2; no one checked the results by hand.
