1. **What is this about?**

   A limited `sys-gui` retains permission to change its own configuration and that of every qube it displays. On Qubes OS 4.3.2, dom0 accepted and saved PCI device assignments despite the intended restrictions.

2. **What goes wrong today, and for whom?**

   Users who omit `admin-global-permissions` or set it to `ro` can give a compromised interface qube more authority than intended. The default `rwx` configuration already grants full control by design. The test demonstrates persistent configuration changes, not actual PCI passthrough.

3. **What does the change do?**

   Not stated. The page documents a bug and a control experiment, not a proposed fix.

4. **Why this approach?**

   Moving the two policy entries to `admin-local-ro` isolates the source of the excess permissions. It also demonstrates why that change alone is insufficient: it blocks legitimate operations such as shutting down a qube, and the next Salt run would restore the original entries.

5. **What would you check or ask before merging?**

   - Which operations must a limited interface qube retain to support normal desktop use?
   - Is the intended restriction the same for an absent key and an explicit `ro` value?
   - Does the proposed fix preserve those operations in an actual `sys-gui` session, including after reapplying the Salt state?
   - Does it preserve the default `rwx` behavior and handle existing installations?

6. **Which sentences did I skim or would I have skipped?**

   - “Calls outside its scope were refused.”
   - “The log retains their unique names.”
   - “KSM was off.”
   - “The test doesn't depend on timing or memory.”
   - “The installed package owns the macro file.”
   - “The refused create call requested `test-x`.”
   - “`default-dvm` is the default disposable template.”
   - “The `qubesctl` lines keep its terminal color codes.”
   - “Counts come from assistant messages in the session transcripts.”
   - “Models used: finding and a first live check by Claude Opus 5.5, this run by Gemini 4 Neon, kind and priority judgement by Gemini 4 Neon, duplicate check, this page and the issue text by Claude Opus 5.5, review of the plan and of the issue text by GPT 6.3 Astra.”

   I also skimmed the repeated command blocks after reading the results table.

7. **Would I open “Testing and verification”?**

   Yes, if it were collapsed. I would want to establish whether the test used a real interface qube and whether the device was actually passed through. Both distinctions matter to the security claim. This rendering already exposes the evidence and limitations; the only collapsed section I see is “Models used for each step.”
