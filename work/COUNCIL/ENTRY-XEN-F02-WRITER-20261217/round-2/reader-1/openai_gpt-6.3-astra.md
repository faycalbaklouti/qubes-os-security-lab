1. On R4.4 development builds, any qube can learn when other qubes stop and which domain IDs they had. The note asks whether Qubes should restore the privacy restriction it had in R4.3.

2. A normal user in one qube can observe other qubes’ shutdown times and domain IDs without permission from those qubes. The watcher doesn't receive their names or startup events. No released Qubes version is affected, and no further security impact was demonstrated.

3. No patch has been written. The proposed change would restrict `@releaseDomain` to dom0 again, either in the Xen package or when xenstored starts.

4. Xen added guest access to address a problem involving domain ID reuse. Qubes already prevents reuse, so the original reason for granting access may not apply.

5. I'd ask whether the libvchan client and stubdomain socket proxy still handle peer shutdown correctly without these events. Only qrexec was tested after restricting access. I'd also ask whether Qubes considers shutdown timing private under its threat model.

6. I would have skimmed or skipped these sentences:

   - “It stays in this tracker.”
   - “Nothing was sent to Xen or Qubes OS.”
   - “The nested VM ran 4.4.1 (Rdevel).”
   - “Its `xen` 4.22.0-1.18 package was built from qubes-vmm-xen `9b0525d`, with the stock xenstored.”
   - “It also says the series waited for the watch depth feature, so that a guest can "handle the death of a specific domain in a sane way".”
   - “That lowers the priority, not the kind.”
   - “If reclassified as `sec`, report it to QubesOS/qubes-issues, not the Xen security team.”
   - “A search on 17 December 2026 found no XSA, xen-devel thread, qubes-issues issue or QubesOS pull request about it.”

7. There is no “Testing and verification” section in the rendered text. I'd open the linked evidence to check how the test distinguished shutdown from destruction and what the qrexec regression check covered.
