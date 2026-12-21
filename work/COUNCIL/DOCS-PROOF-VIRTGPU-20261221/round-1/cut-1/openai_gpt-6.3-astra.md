REPLACE "ring replies can go through a guest mapping that is already gone" WITH "ring replies can use a stale guest mapping" because the opening paragraph explains what happens to the mapping.
REPLACE "The reply then crashes the server, or it lands in whatever the server mapped at that address in the meantime." WITH "The reply then crashes the server or lands in whatever replaced the mapping." because the preceding sentence identifies the mapping.
DELETE "The three commands are still open." because the opening paragraph already names all three unresolved cases.
REPLACE "When the guest attaches a blob to a cross-domain context, the context keeps its own copy of the pointers and writes its replies through them later." WITH "When the guest attaches a blob, the cross-domain context copies the pointers and later writes replies through them." because copying already implies a separate copy.
DELETE "The frontend is no longer part of the reason." because the following sentences explain why the earlier restriction no longer applies.
DELETE "No run here used the frontend." because the Not tested section states this explicitly.
REPLACE "These runs used the server's real `Renderer` at `5b5ebc7c0740`, built with the pinned revisions of its dependencies." WITH "The harness used the server's real `Renderer` at `5b5ebc7c0740` with its pinned dependencies." because the build details appear under Where it ran.
REPLACE "the same, and the unrelated page stays 0" WITH "same; unrelated page stays 0" because both table cells repeat the preceding column's result and wrap heavily on phones.
DELETE "The last row is the order the Linux driver uses." because What goes wrong already explains that order.
DELETE "That fixes the case of the 14 December runs, not the three commands." because the opening paragraph and results table already distinguish the fixed case from the three remaining cases.
DELETE "No run used it." because this sentence follows “The real frontend” under Not tested.
REPLACE "The review of main on 21 December found two more defects in the server. Both only affect availability, so they stay code notes with no security impact shown." WITH "Both defects found on main on 21 December affect only availability. No security impact was shown." because the heading already identifies them as code notes.
REPLACE "The three logs of 21 December are copied without any change." WITH "The three 21 December logs are unchanged." because the shorter wording preserves the distinction from the redacted logs.
DELETE "## Models used for each step" because the immediately following fold is already labelled “Models by step”.
