1. This is a guide for Qubes OS 4.3.2 users to check whether known problems affect their systems and what they can do about them. It starts with official updates, then covers problems that remain, including which workarounds were tested and how to undo them.

2. Users can lose protections they believe are still in place. For example, named disposables can lose their firewall rules after a restart, a VPN qube can send DNS traffic outside the tunnel, and a qube can keep recording after the microphone appears detached. Other problems affect only particular hardware, optional components or community configurations.

3. The guide gives commands to check exposure, apply workarounds, verify the result and restore previous settings. It distinguishes released fixes from proposed patches and explicitly withdraws earlier advice that lacked evidence or could cause harm.

4. Official updates fix only some of the problems. Users need to know what remains exposed, whether a workaround changes normal behavior, and whether anyone has actually tested it. Grouping the contents by component lets readers go directly to their setup.

5. I would check three things before merging:

   - In 0A, why does the loop that changes `kernelopts` proceed when reading the existing value fails? The instructions warn about losing options only after the write.
   - In 8 and 21.2, do the firewall commands stop if shutting down the VPN qube fails? Both sections warn that resetting the rules briefly allows all traffic, but the command blocks continue after a failed shutdown.
   - In 25.2a, how does a reader distinguish a qube-controlled loop device from a legitimate loop-backed volume before removing every matching entry from the LVM devices file?

6. I would have skimmed these sentences because they describe attribution, patch history or internal review rather than what the reader needs to do:

   - “Our packaging PR `qubes-linux-kernel#1427` was closed without a merge because the maintainer applied XSA-546 directly.”
   - “We closed #11328 on 12 December 2026 after that update.”
   - “None of the advisories in this table credits us.”
   - “The fix was also queued for Linux stable on that day.”
   - “So the maintainer removed the packaging patch again on 15 December 2026 as "Already included upstream" (commit).”
   - “The commit is unit-tested and was reviewed by two models.”
   - “Until 14 December 2026 this section called the behavior a leak.”
   - “We closed our own PR `#242` in its favor.”
   - “Models used: text and undo tests by Claude Fable 5.2, revisions by Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, findings and patches by the models named in the linked records.”

7. There is no collapsed “Testing and verification” section in this rendering. I would open the linked test records for the workarounds that change firewall rules, boot settings or storage configuration. I particularly want to see whether the tests followed the published command order and restored non-default settings.
