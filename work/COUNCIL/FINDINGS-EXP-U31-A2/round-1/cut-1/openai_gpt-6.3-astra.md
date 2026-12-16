REPLACE "The kernel of the development branch, 6.18.62, answered such requests too." WITH "The development kernel, 6.18.62, answered them too." because the preceding sentence identifies the requests.
REPLACE "has a demonstrated security impact, so all of them stay in this tracker." WITH "has a demonstrated security impact, so all stay in this tracker." because the pronoun adds nothing.
REPLACE "The receive path of the kernel from the net qube" WITH "The kernel's receive path from the net qube" because the possessive is shorter.
DELETE "The audit ran in two passes." because the next two bullets describe both passes.
REPLACE "The tests used four stubdomain packages. One is the shipped 4.3.4-1. The others are test builds of the R4.3" WITH "The tests used four stubdomain packages: the shipped 4.3.4-1 and three test builds of the R4.3" because one sentence identifies all four packages.
REPLACE "Later source checks settled the versions and commits that neither pass had pinned down." WITH "Later source checks identified the remaining versions and commits." because the preceding bullets already describe both passes.
REPLACE "Rated `bug:mid` by the first pass and `bug:low` after verification." WITH "Lowered from `bug:mid` to `bug:low` after verification." because the correction table identifies the first assessment.
DELETE "A note for a future update." because the finding title and the update advice below the table already say this.
DELETE "So they stay in this tracker." because the introduction and every verdict already state where the findings went.
REPLACE "a kernel update of the stubdomain package would bring those fixes in." WITH "updating the stubdomain kernel would bring in those fixes." because the package is already identified.
REPLACE "The 6.6.44 disassembly is of a rebuild from the R4.3 sources." WITH "The disassembly used a 6.6.44 rebuild from R4.3 sources." because the shorter wording keeps the distinction between rebuilt and shipped binaries.
REPLACE "The frames were accepted, and no offset wrap was tested." WITH "The frames were accepted. Offset wrap wasn't tested." because the two observations are distinct.
REPLACE "Every kernel answered the frames with 0, 2 and 8 tags." WITH "Every kernel answered frames with 0, 2 and 8 tags." because the article adds nothing.
REPLACE "The [proof folder][vlan] has the counts, the logs and the steps to" WITH "The [proof folder][vlan] has counts, logs and steps to" because the repeated articles add nothing.
DELETE "The verification lowered the rating from `bug:mid` to `bug:low`." because both tables already record the downgrade and the following sentences explain its grounds.
REPLACE "A stubdomain with the full kernel logs `vhci_hcd` lines in its console log when it starts." WITH "At startup, the full kernel logs `vhci_hcd` lines to the stubdomain console." because the original repeats “log.”
REPLACE "In the test runs, the toolstack passed an empty command line to the stubdomain kernel." WITH "In the tests, the toolstack passed an empty command line to the stubdomain kernel." because “runs” adds nothing.
DELETE "The shipped packages are not affected." because the verdict table already says the shipped packages work.
REPLACE "The [earlier audit of this kernel][u24] already lists CVE-2026-99057." WITH "The [earlier kernel audit][u24] lists CVE-2026-99057." because “earlier” makes “already” redundant.
REPLACE "The notes of the first pass don't cover the 99 reached fixes without a CVE (97 for the standard kernel)." WITH "The first-pass notes omit the 99 reached fixes without a CVE (97 for the standard kernel)." because the shorter wording retains both counts and the coverage limit.
REPLACE "The later source check confirmed these R4.3 settings ([source check][cp]):" WITH "The [later source check][cp] confirmed these R4.3 settings:" because the link can carry the attribution without repeating it.
REPLACE "These rest on the reading of the first pass only:" WITH "Only the first pass checked these:" because the distinction between the two readings is already established.
