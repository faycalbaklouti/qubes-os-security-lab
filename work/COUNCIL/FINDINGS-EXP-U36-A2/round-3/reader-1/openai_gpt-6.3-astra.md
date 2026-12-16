1. This documents two rounds of testing on the Qubes OS 4.4.1 development image. The most serious finding is that a failed disposable start can leave qubesd unable to reload its configuration. The audit also records five other findings, the checks that passed and which earlier claims the second run overturned.

2. Administrators who change a running disposable template's template can lose management of their system after the next qubesd restart. Other users can encounter premature Whonix or Kicksecure policy changes, halted qubes that appear to be running, failed starts that leave paused domains, stale disposable settings and failed update notifications. Administrators who enable `qubes.Log` can get mixed or missing log lines despite successful acknowledgements. The tests demonstrated no security impact.

3. It adds an audit overview, a shared lab record and five detailed proof pages with traces, reproduction instructions and limitations. It doesn't change Qubes OS or fix the reported bugs.

4. The second run used a fresh copy of the same image and controls to distinguish reproducible bugs from misleading observations. The overview links to the evidence so readers can check individual findings. Five findings stayed in the tracker because maintainers asked for priority on problems users had already reported.

5. I'd check three things before merging:
   - Does the evidence establish that a computer restart fails, or only that qubesd fails to start? The disposable proof shows the latter.
   - Was a halted qube actually started with a 3,072-byte value? The reported live failures used 4,096 and 5,000 bytes. The exact threshold appears to come from the source and the running-qube test.
   - Can another maintainer reproduce the shutdown race and mixed log lines without the original scripts? Both pages say the suggested commands weren't run as written.

6. I skimmed these sentences on subsequent proof pages, where they repeated information I'd already read:

   > Qubes OS 4.4.1 (development) ran in a KVM virtual machine with `qubes-core-dom0` 4.4.1-1.96, from the 14 December 2026 image.

   > KSM was on in the host and off in dom0, and no result depends on timing or memory.

   > The lab record has the versions and hashes.

   > The logs use short names for the test qubes, features and files, and leave out private host names and paths.

   > Nothing else in them was changed.

   > The scripts that drove the runs are not included.

   > The logs show the commands with their return codes and output, but the scripts did some steps directly, and those show only as a result line or not at all.

   > This page says where that matters.

   > Lines starting with `$` ran in dom0, and `IN <qube> $` lines ran inside that qube.

   > Nothing on this page was checked by hand.

   > Written with AI assistance.

7. There's no collapsed “Testing and verification” section in the supplied text. I'd open the disposable proof first because the distinction between a failed disposable start and losing management of the whole system matters most here. The result table and decisive trace lines are already visible.
