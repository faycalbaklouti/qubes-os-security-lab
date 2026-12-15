BLOCKING: none

NON-BLOCKING:
- README, Limits, KSM sentence: "It was on at the KVM host, read there after the runs" (W7 unclear anaphora, flagged by style-check on line 138; the participle clause "read there" also has no clear subject, S3). The facts are correct: every live log has `ksm_run=0 in dom0` on line 2, and `kvm-host-ksm.log` shows `cat /sys/kernel/mm/ksm/run` returning `1` at 22:55:08Z, after the last run at 20:43:54Z. | Rewrite as "KSM was on at the KVM host when it was checked there after the runs ([kvm-host-ksm.log](live/kvm-host-ksm.log))."
- `kvm-host-ksm.log` has none of the header lines the other logs carry: no `### ... system` line, no boot_id and no timestamped identity of the machine. The AGENTS.md rule says "record the boot_id in every log". The reader cannot tell which machine gave the reading. | Add one line with the host's `/proc/sys/kernel/random/boot_id`, taken at the same time. If no new reading is taken, leave the file as it is. Don't add a hostname or an IP.
- README lead, first sentence: the added clause "with the open pull request QubesOS/qubes-core-admin#1013 applied at its head b4f3f4ce" makes the sentence carry two ideas, the effect and the tested revision (S6/S1). | End the sentence after "that it contains." Then add: "This needs the open pull request QubesOS/qubes-core-admin#1013, tested at its head b4f3f4ce."
- The disclosure lines get S6 long_sentence WARNs in both texts. The form is mandatory, and the comment and README lines now match word for word in the same order. | No change. Record the WARN in the lane note as required.
- The timing sentence "The test results don't depend on timing or memory measurements." is true to the logs: the observables are assignment listings, `lspci` output and Xen's device list, and the 51 s and 50 s start times are not used as a result. The `PROHIBITED_FEATURES` link points to lines 59-87 at 16d5a733, which hold both `on_feature_set_or_remove` and `on_tag_set_or_remove` with the `AdminVM` exemption. `dom0-only-check.diff` matches their name, message and `isinstance(vm, qubes.vm.adminvm.AdminVM)` form. | No change.

CHOICE: n/a

VERDICT: ready after the non-blocking changes
