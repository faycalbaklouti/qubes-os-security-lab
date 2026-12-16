1. This reports a regression in R4.4 development where qubesd rejects empty firewall rule lists and notes. It also means cloned or restored qubes can inherit the default accept rule instead of keeping an empty rule list.

2. Users running the affected development build can't delete their last firewall rule or clear their notes. Users cloning or restoring a qube with an empty rule list get an `action=accept` rule instead. R4.3 is unaffected.

3. QubesOS/qubes-core-admin#1019 restores support for empty payloads in both the firewall and notes setter methods.

4. The client already sends an empty payload to clear either value. Accepting it again restores the R4.3 behavior.

5. I'd check that both setters still reject malformed nonempty payloads, that cloning and restoring preserve empty rule lists with the fix, and that a connected qube enforces the expected firewall policy. The report establishes the stored rules but doesn't establish the traffic impact.

6. “Full output and the before/after table are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md).”

   “Written with AI assistance: an AI reproduced the bug and wrote this text, but no person re-ran the steps.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the clone and restore fold because those cases aren't covered by the visible reproduction steps, and the restored rules were read after switching dom0 back to R4.3.
