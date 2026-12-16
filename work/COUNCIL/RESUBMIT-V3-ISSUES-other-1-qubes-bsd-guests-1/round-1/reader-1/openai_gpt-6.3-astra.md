1. Both OpenBSD 8.0 tester images ship without userland security fixes that the README suggests are included. The automatic update check also stays off by default, so users get no warning that patches are available.

2. Users of networked qubes based on either image run an outdated DNS resolver. A malicious net qube or network attacker could attempt to exploit a known buffer overflow through forged DNS answers. The reporter didn't demonstrate control of an affected program.

3. There’s no patch yet. The reporter proposes enabling update checks unless dom0 explicitly disables them and shipping a patched base system.

4. Treating a missing service key as enabled matches the Linux agent and an existing OpenBSD service. Shipping a patched base would protect new installations before their first update.

5. I’d check that the update check runs by default, respects an explicit disable, and reports pending updates to dom0. I’d also check that both images include the advertised errata and that the two statically linked programs were rebuilt against the patched libc.

6. I would have skimmed these sentences:
   - “I'm reporting this publicly because private reporting is off, SECURITY.md lists no other contact, and OpenBSD already documents the bugs in its errata.”
   - “Written with AI assistance: the AI found the problems, ran the tests on Qubes OS 4.3.2 and wrote this text.”
   - “No person re-ran the steps by hand.”

7. There’s no “Testing and verification” section. I’d open “Decisive lines” to check the evidence for the missing patches, the absent update notice, and the claim that the statically linked programs retain the old resolver after updating.
