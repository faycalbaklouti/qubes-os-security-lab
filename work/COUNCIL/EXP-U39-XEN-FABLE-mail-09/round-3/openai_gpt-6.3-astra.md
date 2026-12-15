BLOCKING:
- The report addresses a public list despite identifying a possible cross-domain security issue. | Xen's [AGENTS.md, §§1 and 5](https://github.com/xen-project/xen/blob/3ddf525d3708/AGENTS.md) requires private reporting first. Copying the security team on a public message does not satisfy that requirement. The context records the deliberate departure but supplies no clearance from Xen. | Change the recipient to security@xenproject.org alone and omit the public proof link pending the team's decision.

NON-BLOCKING:
- S1, T1: "After a forced PCI detach, the old HVM guest can still read and set the MSI-X mask bits of its former device." | Lead with the actor: "An HVM guest can still read and change its former device's MSI-X mask bits after a forced PCI detach."
- W4, T7: "With upstream xl, the guest or its device model has to leave the unplug request unanswered until it times out" presents an untested condition as necessary. | Separate the source inference from the observation: "I didn't test the upstream xl unplug path."
- S3, T7: "A USB device plugged in now isn't seen." | Name the observer and limit the claim to the tested device: "dom0 didn't detect the USB tablet."
- W4, T7: "read only its own masked entries" assigns ownership to the returned values. The modified-build log at line 79 records three masked values, not their provenance. | "The guest read three masked entries."
- S6, T2: "The old guest then read only its own masked entries, and its write didn't reach the vector of dom0, which saw the tablet." | Split the observations: "The mask state in dom0 didn't change. dom0 detected the tablet."
- T7: "All runs were in a Qubes OS 4.3.2 system nested under KVM" leaves the emulated controller implicit. | Identify the emulated controller and state that physical hardware wasn't tested. The [Xen reporting handbook](https://handbook.xenproject.org/contribution/reporting-bugs.html#what-to-include) asks for the relevant configuration.
- Keep the component and symptom in the subject, the administrator precondition, the reset warning, the package version, the negative control and the distinction between executed and inspected releases. Keep the source references separate from the observed effect. These decisions follow the [reporting handbook](https://handbook.xenproject.org/contribution/reporting-bugs.html) and the supplied Xen policy §5.4. | Retain plain text, concise observations and explicit AI attribution. Omit patch trailers and HTML folds. The PR-only D2.6 rule does not apply.
- The mechanical check exited successfully but skipped its linguistic detectors because spaCy was unavailable. | Record that limitation. The published proof URL, historical version attribution and upstream behaviour remain independently unverified.

CHOICE: Prefer cleanup at deassignment over returning `-EBUSY`, because it keeps the ownership invariant in Xen without requiring a new toolstack recovery path. The supplied comparison supports that direction, but does not establish a maintainer preference or prove the implementation safe in every case. Keep the design question open.

VERDICT: blocks submission
