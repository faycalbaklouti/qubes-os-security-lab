1. The audit found that a compromised Split Browser disposable can plant bookmarks that open privileged browser pages or local files in a later disposable. With UTF-8 enabled, it can also disguise a bookmark's destination in the chooser. Two live runs confirmed the behavior but showed no security impact, so the findings stay in the tracker as low-priority hardening.

2. Split Browser users who select a planted bookmark can open browser settings or files belonging to the new disposable. Users who enable UTF-8 can also see a different address from the one they open. Switching back to ASCII doesn't repair existing entries. A compromised disposable can also trigger a login database prompt in the persistent qube.

3. The audit revises the earlier security assessment and documents the live results. A prototype opens bookmarks with a null principal and filters control characters and bidi marks. It still allows wide spaces to disguise addresses. Nothing was submitted upstream.

4. The null principal blocked the tested privileged and local addresses while ordinary HTTP bookmarks still worked. Filtering titles addresses the misleading display, although the prototype doesn't cover differences in character width. The downgrade reflects the lack of demonstrated harm beyond the observed behavior.

5. I'd check whether the proof supports the claims across all three browsers, particularly where stock runs missed pages. I'd also ask whether the misleading destination changes the security assessment when someone uses the login chooser afterward. That scenario remains untested. Before merging the prototype itself, I'd want the wide-character case resolved and ordinary HTTPS bookmarks tested.

6. I would have skimmed these sentences because they repeat earlier findings or describe the review process:

   > An earlier review rated it a medium security issue pending a live Firefox check after a script test ([coverage page][coverage]).

   > The independent check repeated the code review and added a second live run.

   > These pages use its additional results:

   > The five requests of the concurrency check were all saved, so many requests at once are no problem.

   > A long or wide title can't change which part of a chooser line is the URL.

   > Models used: finding by an earlier code review (its model is not recorded), first run by Claude Opus 5.5 and Gemini 4 Neon, prototype patch code and script test by Gemini 4 Neon, second run by Gemini 4 Neon, source and log re-checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra.

7. There's no collapsed “Testing and verification” section in the rendered text. I'd open the linked proof folder to check the browser results and the remaining UTF-8 display problem. The visible text already tells me what was tested and where the evidence stops.
