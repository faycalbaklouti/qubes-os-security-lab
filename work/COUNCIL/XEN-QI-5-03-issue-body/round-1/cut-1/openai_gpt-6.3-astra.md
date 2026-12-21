DELETE " or `sys-usb-dm`" because `sys-net-dm` already illustrates the affected configuration.
REPLACE "Compromising QEMU first is required but wasn't demonstrated." WITH "The required QEMU compromise wasn't demonstrated." because the opening sentence already establishes the sequence.
DELETE "The proof uses `dmprobe` and `shipped-hypervisor/scripts/dm-install.sh`, `dm-run.sh`, `dmcmd.sh` and `restore-stubdom.sh`." because the preceding proof link directs readers to the procedure, and the five filenames add no instructions.
REPLACE "I tested this in Qubes OS 4.3.2 under KVM" WITH "I tested under KVM" because the summary already identifies the tested Qubes OS release.
REPLACE "Observed trace (decisive lines; full logs on the proof page)" WITH "Observed trace (full logs on the proof page)" because readers can see that the trace is an excerpt.
