REPLACE "It skips the IBPB on entry from a PV guest, and" WITH "It skips IBPB on PV entry, and" because the preceding sentence identifies the guest type.
REPLACE "that option also turns off the IBPB on context switch." WITH "the option disables IBPB on context switch." because the conjunction already links the two missing barriers.
REPLACE "rest of my audit in a public GitHub repository." WITH "rest of my audit publicly on GitHub." because the proof link identifies the repository.
DELETE "The cause is broader than IBPB. " because the next sentence names the other skipped actions.
REPLACE "On the way out, restore_all_guest jumps to the ERETU" WITH "restore_all_guest jumps to the ERETU" because the following line already identifies the exit path.
REPLACE "So I think this is a security issue under the Xen security policy for" WITH "I consider this a security issue under Xen's policy for" because this preserves the author's judgment without repeating “security”.
REPLACE "Qubes OS R4.4, still in development," WITH "Qubes OS R4.4 (in development)" because the parenthesis keeps the release status more briefly.
REPLACE "Until this is fixed, booting with fred=0 avoids it." WITH "Booting with fred=0 avoids the bug." because the workaround needs no introductory clause.
REPLACE "built with a small instrumentation that counts WRMSR by MSR" WITH "instrumented to count WRMSR by MSR" because the size of the instrumentation adds nothing to the measurement.
REPLACE "covers dom0 too, so the test domain counts." WITH "covers dom0 too." because the preceding sentence already identifies the test domain as dom0.
REPLACE "so for those I have only the source and the disassembly." WITH "so only source and disassembly show those skips." because this states the same evidence limit directly.
