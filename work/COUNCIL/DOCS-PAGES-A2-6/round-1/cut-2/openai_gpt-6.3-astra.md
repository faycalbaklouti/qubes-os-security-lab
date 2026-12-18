REPLACE "The one drift found is an unused line in one init script, described below." WITH "The only drift was one unused line in an init script." because the following section gives the details.
DELETE "The port does have real defects." because the next sentence lists them.
REPLACE "this paragraph used to compare 5 of 5 packets leaked before the fix (daemon stopped cleanly) with 0 of 5 after (daemon killed with `SIGKILL`), two different ways of stopping it." WITH "the earlier comparison used different stops: 5 of 5 packets leaked before the fix (clean stop) and 0 of 5 after (`SIGKILL`)." because the correction needs the different test conditions and results, not the editing history.
REPLACE "What the patch fixes is the case where `qubes-network` (re)starts while `qubes-firewall` isn't running:" WITH "The patch fixes forwarding when `qubes-network` starts or restarts while `qubes-firewall` is down:" because this states the affected case directly.
DELETE "Nothing beyond the published sources and the overlay. Here is what was checked." because the opening already gives the bounded finding and the table lists the checks.
DELETE "The two rebuild differences are explained too." because the preceding table counts both differences and the next sentences explain them.
DELETE "One line of drift was found." because the opening already gives the count and the next sentence identifies the line.
DELETE "SHA-256 of each audited release file:" because the heading and column names already identify the hashes and files.
DELETE "Two limits apply." because the following sentences state both limits directly.
REPLACE "A good signature proves the releases come from the same key holder, not who that person is." WITH "A valid signature confirms a common key holder, not their identity." because this preserves the limit on what the signatures prove.
REPLACE "Also, the install docs use `qvm-template install --nogpgcheck`, so you have to check the detached `.asc` yourself." WITH "The install docs use `qvm-template install --nogpgcheck`, so verify the detached `.asc` yourself." because the instruction needs no transition.
DELETE "The \"Proven on\" column keeps evidence tiers apart." because the following sentences define each evidence tier.
REPLACE "so only `/rw` is really affected" WITH "so only `/rw` is affected" because the qualifier adds nothing to the corrected finding.
REPLACE "One earlier claim was wrong and is withdrawn here." WITH "The earlier attribution to Devuan is withdrawn." because this identifies the withdrawn claim directly.
DELETE "The cause isn't the Devuan port." because the revised withdrawal identifies the attribution and the next sentence establishes the upstream cause.
REPLACE "Run these as root inside a qube based on the Devuan template." WITH "Run as root in a qube based on the Devuan template." because the command block makes the object clear.
DELETE "Note on evidence scope:" because the two trace descriptions already distinguish the script versions and their results.
REPLACE "ran the pre-update version of this script before the `/dev/xvdb /rw` `nodev` `sed` line was added." WITH "ran the script before it included the `/dev/xvdb /rw` `nodev` `sed` line." because both time references describe the same revision.
REPLACE "That name is a round robin of volunteer mirrors, and none of them has a certificate for it, so `apt-get update` failed afterwards" WITH "That name rotates among volunteer mirrors, none with a certificate for it, so `apt-get update` failed" because this keeps the cause and result without repeating the timing.
REPLACE "If you ran the old version, run the current one again, or replace" WITH "If you ran the old version, run the current one or replace" because the current version may be new to the reader.
REPLACE "The resulting `fstab` lines are:" WITH "Resulting `fstab` lines:" because the code block supplies the lines.
REPLACE "v2 keeps the mirrors the release already uses and adds only `-updates` (stock already has `-security`)." WITH "v2 keeps the stock mirrors and adds only `-updates` (stock includes `-security`)." because this preserves both the mirror choice and the distinction between the update channels.
REPLACE "SHA-256 of the three files, in the format `sha256sum -c` reads in the patch folder:" WITH "SHA-256 for the three files, ready for `sha256sum -c` in the patch folder:" because the shorter introduction retains the count, command and working directory.
