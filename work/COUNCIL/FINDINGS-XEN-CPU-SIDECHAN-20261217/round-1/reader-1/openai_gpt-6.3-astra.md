1. The audit reviews which Xen CPU protections Qubes OS 4.3 should enable by default. It recommends eager FPU switching because the tests showed that one qube could detect another qube's AVX activity. It found no comparable reason to change the other three defaults.

2. On systems where Xen switches FPU state lazily, a qube can tell whether the previous qube on the same core used AVX registers. The tests showed activity, not register contents. The default behavior on actual AMD hardware under Xen remains untested.

3. It updates the advisory, workarounds and audit notes with results from Xen 4.19.6-9. It adds two proof pages, documents which boot options Xen recognizes and corrects earlier claims about CPU mitigations. It doesn't change Xen or Qubes defaults.

4. Eager switching eliminated the observed signal and follows the direction Linux and Xen have already taken. The Xeon tests found no measurable cost, though the cost on AMD remains unknown. The other proposed changes lack evidence of a corresponding attack under the configuration reviewed.

5. I'd check four things before merging:

   - Does the evidence support the claim that Qubes blocks *every* cross-domain CPU attack covered by a Xen advisory? That conclusion is broader than the reported tests.
   - Why does the advisory say an empty invalid-option check means Xen accepted every option when the boot-test record says rejected options can produce no message?
   - Does the audit distinguish consistently between settings reported at boot and protections verified at runtime?
   - Can a reader reproduce the 19-of-19 pattern score from the published data without the omitted scoring script?

6. I would have skipped these sentences because they repeat information, describe the review process or add little to the merge decision:

   - “This review cites each attack's requirements and results and omits attack steps.”
   - “And two to four new hardware bugs arrive each year.”
   - “New hardware bugs keep coming, two to four a year since 2023.”
   - “Those checks are under "Live check".”
   - “We checked a second, wider analysis against the R4.3 code, boot tests and runs in a nested Qubes OS dom0.”
   - “The verdicts below supersede any conflicting claims.”
   - “Nothing from it was sent upstream: the one default change it supports is the one [our comment on the issue][c16] already recommends.”
   - “The remaining background topics in row 13 made no claims and received no further checks.”

7. Yes. I'd want to see which conclusions come from real hardware, which come from a simulated CPU identity and which come from source inspection alone. There isn't a collapsed “Testing and verification” section in the supplied text, so I'd use the verification table and linked proof pages.
