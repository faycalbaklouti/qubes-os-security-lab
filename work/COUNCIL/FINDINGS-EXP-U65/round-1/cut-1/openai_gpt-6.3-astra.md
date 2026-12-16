REPLACE "The second run rated it `sec:mid` and widened the trigger. The first run had proposed `sec:low`; the second run's rating stands." WITH "The second run widened the trigger and raised the rating from `sec:low` to `sec:mid`." because the classification already gives the final rating.
REPLACE "See the [proof][proof] for the logs, scripts and screenshots, and the [audit notes][notes] for the rest of this audit." WITH "See the [proof][proof] for logs, scripts and screenshots, and the [audit notes][notes] for other findings." because the links already name the documents.
REPLACE "No fix exists, and none was written." WITH "No fix exists." because the second clause repeats the first.
REPLACE "Three small behaviours without security impact are noted below." WITH "Three other observations had no security impact." because the table immediately follows.
DELETE "None of the three has a security impact." because the opening paragraph already says this.
DELETE "The refused paste stays refused." because the findings table already says the policy refused the paste.
DELETE "The late drawing only delays when an unfocused prompt appears." because the table already gives the delay and the focus condition.
REPLACE "## Corrections made by the second run" WITH "## Corrections from the second run" because the shorter heading identifies the same source.
REPLACE "Where the two runs differ, the second run stands." WITH "The second run takes precedence." because this states the same rule directly.
REPLACE "## What was audited, and how" WITH "## Test environment and scope" because the tables list versions, test environments and coverage.
REPLACE "The [advisory][adv] explains the impact and the workarounds, and the [audit notes][notes] list every result of this audit." WITH "The [advisory][adv] covers impact and workarounds. The [audit notes][notes] list all results." because the document names already establish the context.
REPLACE "The same run as a [10-second video](media/qrexec-prompt-hidden-after-answered-prompt-kde-plasma.webm) (WebM, it downloads from the repository)." WITH "[10-second video of the same run](media/qrexec-prompt-hidden-after-answered-prompt-kde-plasma.webm) (WebM download)." because the link and format already identify the recording.
REPLACE "There is no GPU, so KWin composites with llvmpipe." WITH "Without a GPU, KWin uses llvmpipe for compositing." because the shorter construction keeps the reason and the rendering method.
REPLACE "Each run folder holds these files:" WITH "Files in each run folder:" because the table supplies the rest.
REPLACE "the plan of the run" WITH "the run plan" because the shorter label means the same thing.
REPLACE "the log of the test client" WITH "the test client's log" because the possessive is shorter.
REPLACE "The second run used another test system with the same versions, in a virtual machine on another host." WITH "The second run used the same versions in a VM on another host." because the separate host and VM already establish that it was another test system.
DELETE "Its files are in `recheck/`." because every path in the following table starts with `recheck/`.
