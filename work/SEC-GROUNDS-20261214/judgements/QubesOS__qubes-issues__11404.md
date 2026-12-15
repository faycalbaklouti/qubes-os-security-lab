# QubesOS/qubes-issues#11404

installer: fresh R4.3 installs trust the devel and community-templates RPM keys in dom0 [sec:mid]

Decision: left as is.

Lead names the attacker (a compromised UpdateVM), the effect (devel-key builds accepted in a normal dom0 update) and the precedent (#8632, labelled security and P: major, fixed). Actual behavior shows dom0 accepting a devel build through the real sys-firewall UpdateVM; Additional information states the UpdateVM can't sign anything.
