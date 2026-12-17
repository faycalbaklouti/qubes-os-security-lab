DELETE "PV guests get no IBPB at all on a Xen host that uses FRED event delivery and boots with IBPB on entry enabled." because the title states the result and the next two sentences explain why.
REPLACE "The precondition is FRED in use, which is the default on AMD CPUs that have it." WITH "FRED must be in use, as it is by default on AMD CPUs that support it." because this states the same precondition directly.
DELETE "The skip is broader than IBPB." because the next sentence says exactly what else Xen skips.
REPLACE "The emulator is Bochs `7b1baa792be0` with its `wildcat_lake` model, an Intel CPU with FRED, and one CPU." WITH "Bochs `7b1baa792be0` emulated one Intel CPU with FRED (`wildcat_lake`)." because this keeps the emulator version, CPU model and count without repeating CPU.
REPLACE "The plain `spec-ctrl=ibpb-entry` covers dom0 too, which is why the test domain gets IBPBs under IDT." WITH "Plain `spec-ctrl=ibpb-entry` covers dom0, so the test domain gets IBPBs under IDT." because this keeps the explanation for the IDT counts.
REPLACE "The disassembly of the staging build is in `logs/objdump-fred-paths.txt`." WITH "See `logs/objdump-fred-paths.txt` for the staging disassembly." because this keeps the evidence reference.
REPLACE "Nothing in `spec_ctrl.c` or `spec_ctrl_asm.h` checks for FRED." WITH "Neither `spec_ctrl.c` nor `spec_ctrl_asm.h` checks for FRED." because this states the same finding more directly.
REPLACE "An earlier version of this page, in tracker commit `676ae588e037`, said the default options lose nothing on AMD." WITH "Tracker commit `676ae588e037` said the default options lose nothing on AMD." because the commit identifies the earlier claim and the next sentence preserves the correction.
REPLACE "Booting with `fred=0` avoids the problem, as the IDT column of the table shows." WITH "Booting with `fred=0` avoids the problem (see the IDT column)." because this keeps the workaround and its evidence.
REPLACE "Real FRED hardware, neither AMD nor Intel, and what real Zen 6 CPUs report." WITH "Real AMD or Intel FRED hardware and Zen 6 CPUID values." because the heading already says these were not tested.
DELETE "That case wasn't tested either." because the case is already under Not tested.
DELETE "FRED on Intel is tech preview." because the introduction already states Intel's support status.
REPLACE "KSM was on on that host." WITH "KSM was enabled." because the heading already identifies the host.
