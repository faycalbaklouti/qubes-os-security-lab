DELETE ", most important first" because the section heading already gives the ranking order.
REPLACE "Each effect below was observed on a running system, and its trace lists the packages it ran with." WITH "Each trace lists the packages used." because the opening paragraph already says all eleven effects were observed live.
REPLACE "Each row links its advisory, which has the commits, measurements and test counts behind the row." WITH "Each linked advisory lists the commits, measurements and test counts." because the table already shows where the links are.
REPLACE "The states of issues and pull requests were checked on 15 December 2026." WITH "Issue and PR status checked 15 December 2026." because only the date of the check matters here.
REPLACE "after the microphone is detached (default install, after the microphone was attached)" WITH "after the microphone is detached (default install)" because detachment implies prior attachment.
REPLACE "all 5.00 s of the 5.00 s of that audio played after the detach" WITH "all 5.00 s of audio played after the detach" because the duration need only appear once.
REPLACE "User-made setups: fix them with the workarounds." WITH "Use the workarounds." because the heading already limits the finding to user-made setups.
REPLACE "Software in the qube keeps, with no time limit, access that the user granted for a few minutes, while Qubes shows it as blocked." WITH "Software in the qube keeps the temporary access indefinitely." because the preceding sentence already describes the misleading firewall display.
REPLACE "After the firewall of a running qube was tightened, an ongoing `ping` kept getting replies." WITH "An ongoing `ping` kept getting replies." because the heading already states when this happens.
REPLACE "dom0 draws the title bar and colored frame so that the user can tell which qube a window belongs to." WITH "dom0 identifies each window's qube by its title bar and colored frame." because this retains the security purpose without explaining the desktop at length.
REPLACE "Qubes has published four bulletins that fix issues described in this repository. Each of them says that all supported Qubes OS releases are affected." WITH "All four bulletins below say the issues affect every supported Qubes OS release." because the heading and table already identify the fixes.
DELETE "None is an official Qubes bulletin." because the introduction already makes this distinction for every report.
REPLACE "Each was tested on Qubes OS 4.3.2 nested under KVM, as its row describes." WITH "All five were tested on Qubes OS 4.3.2 nested under KVM." because the reference to the rows adds nothing.
DELETE "The upgrade row compared the official and a patched upgrade tool, starting from R4.2.4, and the Btrfs row compared the system with and without an LVM devices file." because both rows give these comparisons in their proof sections.
DELETE "For both rows only a denial of service was shown." because each LVM row explicitly states this limit.
REPLACE "They are not in the ranked tables above, and the [advisory index][advisories] lists them all." WITH "All nine appear in the [advisory index][advisories], outside the ranked tables above." because the shorter sentence preserves both locations.
REPLACE "17 open security issues and PRs got a first paragraph that says on what grounds each one is a security issue." WITH "17 open issues and PRs now explain their security impact in the first paragraph." because the original repeats the classification.
REPLACE "Each row links its advisory, which has the commits, versions and test counts behind the row." WITH "Each linked advisory lists the commits, versions and test counts." because the table already shows where the links are.
REPLACE "It needs a stubdomain that is already compromised, and the booted proof ran" WITH "The booted proof ran" because the preceding sentence already specifies a compromised stubdomain.
REPLACE "Later, the fixes for qubes-shared-folders, shaker, ansible-qubes, qubes-pass, qubes-screenshooter and qubes-keepass ran end to end on bare-metal Qubes OS 4.3.2. Their proofs:" WITH "Six fixes later ran end to end on bare-metal Qubes OS 4.3.2:" because the six proof links immediately name the projects.
DELETE "They gave three reasons." because the reasons follow immediately.
DELETE "Zero indirect branches in key binaries." because the next sentence gives the exact disassembly results and their scope.
REPLACE "Together: 204/204 + 34/34 = 238/238 audited repositories." WITH "All 238 repositories were audited." because the preceding links already give both counts.
DELETE "A `git ls-remote` check on 5 Dec found only `qubes-gui-daemon` moved, to `4d8c2519ec`." because the package record repeats the result with the exact time.
REPLACE "All of these are code, build and model reviews. None of them is a live test." WITH "These are code, build and model reviews, not live tests." because the evidence distinction fits in one sentence.
DELETE "The record below names the models, the rounds and the results." because the fold immediately below describes its contents.
REPLACE "Round 2 gives code PASS for all six revised files, which are the published ones now." WITH "Round 2 passed all six published revisions." because the relative clause repeats which files passed.
