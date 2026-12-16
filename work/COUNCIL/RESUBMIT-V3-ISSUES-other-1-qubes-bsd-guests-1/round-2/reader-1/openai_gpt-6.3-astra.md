1. Both OpenBSD 8.0 tester images ship without the userland security fixes the README suggests they include. The update checker also misinterprets a missing service key, so users get no notice from dom0 that patches are available.

2. Networked qubes based on either image remain exposed to known OpenBSD bugs until the template is updated. A malicious net qube or an attacker on the network path could try to exploit the DNS resolver overflow. The report confirms the vulnerable code is present but doesn't demonstrate exploitation.

3. No fix has been written or tested. The report proposes enabling update checks unless dom0 explicitly disables them and shipping a patched base system.

4. dom0 normally leaves the service key absent. Treating absence as enabled matches the Linux agent and an existing OpenBSD service. Shipping a patched base would protect new installations before their first update.

5. I'd check that a missing key enables notifications, an explicit disable still works, and a successful update clears the notice. I'd also ask whether the image build will rebuild the two statically linked utilities against the patched libc.

6. I skimmed these sentences:

   > This report is public because private reporting is off, SECURITY.md lists no other contact, and OpenBSD already documents these bugs.

   > Written with AI assistance: the AI found the problems, ran the tests on Qubes OS 4.3.2 and wrote this text.

   > No person re-ran the steps by hand.

7. There's no “Testing and verification” section. I'd open “Decisive lines” to check the evidence that both images contain the old resolver code and that dom0 receives no update notice despite available patches.
