REPLACE "This folder holds a two-stage demonstrator for two dom0 bugs that a compromised qube can trigger." WITH "This two-stage demonstrator shows how a compromised qube can trigger two dom0 bugs." because the folder needs no introduction.
DELETE "Both bugs are fixed." because the next two sentences identify both fixes.
REPLACE "## Bottom line" WITH "## Findings" because the section reports the observed effects.
REPLACE "H09-01 works as an information leak. A compromised qube can receive leftover bytes from dom0 userspace memory in QubesDB headers." WITH "H09-01 leaks leftover bytes from dom0 userspace memory to a compromised qube through QubesDB headers." because the second sentence already describes the leak.
REPLACE "H10-01 works as a bounded kernel lifetime bug." WITH "H10-01 is a bounded kernel lifetime bug." because the classification needs no qualification.
REPLACE "## Final measured result" WITH "## Measurements" because the table already identifies the live results.
REPLACE "The guest-side remote ports were **23 and 25**. The actual dom0 local ports were **582 and 583**." WITH "The guest remote ports were **23 and 25**; the dom0 local ports were **582 and 583**." because the contrast is clear without the extra qualifiers.
REPLACE "Earlier upcall counts used the guest port numbers as a dom0 filter, so this difference invalidates them" WITH "Earlier upcall counts are invalid because they used guest port numbers to filter dom0 events" because this states the correction directly.
REPLACE "## What the reclaim work found" WITH "## Reclaim results" because the shorter heading identifies the same subject.
DELETE " without writing their contents" because read-only direct I/O already states that limitation.
REPLACE "In all of these cases," WITH "In every case," because both refer to the same observations.
REPLACE "Other investigated ideas did not yield a usable bridge:" WITH "Other unsuccessful approaches:" because the section already states that no usable bridge was found.
REPLACE "The summary counts of the decisive H10-01 run, listed below" WITH "Summary counts from the decisive H10-01 run" because the list immediately follows the table.
REPLACE "Earlier claims that were withdrawn or corrected" WITH "Withdrawn or corrected claims" because both descriptions preserve the retraction.
REPLACE "## How to describe the result" WITH "## Reporting limits" because the section defines the limits of the claim.
