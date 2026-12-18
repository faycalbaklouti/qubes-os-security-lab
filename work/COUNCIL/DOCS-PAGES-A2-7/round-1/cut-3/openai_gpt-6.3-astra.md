REPLACE "This folder holds the harness that recorded Trace 43 on Qubes OS 4.3.2. It has" WITH "This harness recorded Trace 43 on Qubes OS 4.3.2. It includes" because the title already identifies the harness.
REPLACE "The trace checks three things in `qubes-gui-daemon` `4.3.20-1.fc41`:" WITH "The three checks cover" because the title already names the daemon and version.
REPLACE "The harness uses eight kinds of lab assistance and scope limits, all disclosed here:" WITH "Eight notes on lab assistance and scope:" because the numbered list supplies the details.
DELETE "The guest GUI agent was stopped. " because the next sentence names the service, the qube and the privileges used to stop it.
DELETE "`qubes.SetMonitorLayout` was stubbed. " because the next sentence identifies the service and gives the exact stub.
DELETE "The `dom0` watcher was paused and screen blanking turned off. " because the safety paragraph and the following sentences already describe both actions.
DELETE "The 4.3.20 RPM was unpacked beside the installed packages, and the daemon path was overridden in-process for a running qube. " because the following sentences give the same version, installation state, path override and running-qube condition.
DELETE "`qubes-guid` was started by hand, in the foreground. " because the next sentence says exactly which runs used that launch method.
DELETE "Part A raised the popup and tested the `1x1` image live. " because the following sentences describe both actions and give the live result.
DELETE "Teardown and cleanup. " because the next sentence starts with the teardown command.
REPLACE "The `dom0` QubesDB daemon was still a patched binary when Trace 43 ran (`02:43 UTC`)." WITH "Trace 43 ran at `02:43 UTC` with a patched `dom0` QubesDB daemon." because the later sentence identifies the binary and patch.
REPLACE "SHA-256 of the five files, in the format `sha256sum -c` reads:" WITH "SHA-256 checksums for all five files (`sha256sum -c` format):" because the command already identifies the verification format.
