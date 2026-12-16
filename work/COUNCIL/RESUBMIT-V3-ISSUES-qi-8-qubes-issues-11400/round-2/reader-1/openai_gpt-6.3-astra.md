1. On R4.4 development builds, qubesd rejects the empty payload that clients send to clear firewall rules or notes. This also means cloning or restoring a qube with no firewall rules leaves the new qube with the default accept rule. R4.3 is unaffected.

2. Users trying to delete the last firewall rule or clear a qube’s notes get a protocol error, and the old values remain. Users cloning or restoring a qube with an empty rule list get `action=accept` instead. The effect on network traffic was not tested.

3. Not stated. The issue links to qubes-core-admin#1019 but doesn't describe the change.

4. Not stated.

5. I'd check that the fix accepts empty payloads for both setters without changing how they handle nonempty values. I'd also want to see clone and restore preserve the empty rule list on the patched build, and confirm the resulting firewall behavior with a connected qube.

6. “Full output and the before/after table are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md).”

   “Written with AI assistance: an AI reproduced the bug and wrote this text, but no person re-ran the steps.”

7. There is no “Testing and verification” section. I'd open the clone and restore fold because the visible reproduction steps cover only the two deletions, and the restored rule list was read after switching dom0 back to R4.3.
