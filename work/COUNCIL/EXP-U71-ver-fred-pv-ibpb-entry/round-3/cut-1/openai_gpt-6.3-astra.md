REPLACE "Xen never issues IBPB for PV guests when it uses FRED and boots with" WITH "Xen issues no IBPB for PV guests with FRED and" because the shorter opening keeps both preconditions.
REPLACE "With FRED, entries from and exits to PV guests skip" WITH "The FRED entry and exit paths for PV guests skip" because it names both paths directly.
REPLACE "and the command-line documentation calls it fully supported there." WITH "and the command-line documentation calls it fully supported." because the sentence already identifies AMD.
REPLACE "The same documentation" WITH "It" because the preceding sentence names the documentation.
REPLACE "From reading the code, I expect the same result on AMD" WITH "The code suggests the same result on AMD" because it keeps the distinction between source analysis and testing.
REPLACE "The FRED paths are the same for every vendor" WITH "All vendors share the FRED paths" because it states the same reason more directly.
REPLACE "In a build with both PV and HVM support, which is the default, it then" WITH "In the default build with PV and HVM support, it then" because the parenthetical interrupts the explanation.
DELETE ", as the table below shows" because the table already identifies the measured result.
REPLACE "Booting with fred=0 avoids the bug, as the IDT column of the table below shows." WITH "Booting with fred=0 avoids the bug." because the table labels the IDT column with that option.
DELETE "The plain spec-ctrl=ibpb-entry covers dom0 too." because the documentation quotation already explains why the option covers dom0.
REPLACE "The boot log and the code show that IBPB on context switch is off, but I didn't measure it." WITH "I didn't measure IBPB on context switch." because the opening already identifies the boot log and code as the evidence.
REPLACE "I think a fix needs the FRED entry and exit paths to run the PV speculation actions that the IDT paths run." WITH "The FRED entry and exit paths should run the same PV speculation actions as the IDT paths." because the recommendation needs no introductory hedge.
REPLACE "As an interim step, I suggest that Xen keep IBPB on context switch whenever FRED is in use." WITH "Until then, Xen should keep IBPB on context switch with FRED." because it keeps the interim recommendation and its scope.
REPLACE "This is a different bug from the other FRED report I sent on 17 December" WITH "This differs from my other FRED report of 17 December" because the quoted subject already identifies the separate report.
