BLOCKING: none

NON-BLOCKING:
- Commit body sentence "Set read-only=yes there, also over an explicit read-only=no." uses clipped, unidiomatic phrasing ("also over", T5) and slightly over-specifies the source with "explicit" (T7), since alias_probe.out shows dynamic attach can write read-only=no into a stored assignment's shared options dictionary even when the administrator did not set it. | Reword that sentence in plain prose to say that xen.xml overrides any read-only=no option on the assignment, removing the clipped preposition and the qualifier "explicit".
- In qubes/tests/vm/qubesvm.py, test_617_libvirt_xml_required_block_read_only gives its mode-r assignments only empty options or read-only=no alone, so catching a template mistake that drops sibling options currently relies on test_600_libvirt_xml_hvm_cdrom_boot (which sets devtype on a mode-r device) rather than test_617 itself (qubes-code-quality C4.5). | Include an extra option such as frontend-dev on one of the mode-r entries in test_617 and check that the rendered disk preserves its target alongside the readonly element while leaving stored options untouched.

CHOICE: Option D (the revised patch in templates/libvirt/xen.xml), because it fixes before-boot required block devices at their owner in 3 non-test lines (matching the repository median of 5 non-test lines in qubes-core-admin.md section 5 and Marek's dynamic vs before-boot split in commit 6c7af109) without regressing writable detach as option A does (detach_probe.out), without mutating persisted assignment options as option B would, and without failing startup on stored read-only=no values written through DeviceAssignment.clone() aliasing as option C would (alias_probe.out, qubes-code-quality C3.3).

VERDICT: ready
