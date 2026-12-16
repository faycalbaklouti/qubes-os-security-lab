1. This page records the evidence for six findings held back on 12 December. Five are minor bugs, and the sixth concerns documented backup behavior and a reported hang. None demonstrated a security impact.

2. Network qubes can miss two IPv6 limits, preloaded disposables can retain outdated settings, and backup verification can hang. Split Browser users can inherit unwanted bookmarks, upgrades can fail, and template users can encounter ownership or file-opening problems. The evidence varies by finding.

3. The change documents what was tested, corrects the original reports, and links the available evidence. It makes no software changes.

4. The evidence doesn't support security claims, and maintainers asked contributors to prioritize bugs reported by users. Keeping these findings in the tracker preserves the results without opening upstream issues.

5. I'd check that the linked records support each verdict. I'd also ask why the findings table presents the backup hang as established when the harness saved no output and the live log was withdrawn. The statement that verifier corrections take precedence also needs qualification: the submission reviewer overruled the verifier on U8-03.

6. I would have skipped these sentences:

   > The findings come from four audits: U6 on network qubes, U7 on policy and cross-component chains, U8 on Mirage, backups and split tools, and U12 on templates and contrib packages.

   > U7-02: the verifier confirmed the bug and rejected the patch, as its record describes.

   > U8-03: the verifier's live log was withdrawn and its `sec:mid` proposal rejected.

   > U8-06: the finder rated it a user-to-root issue, and the verifier downgraded it.

   > The later audits that their records name made the reruns.

7. There's no collapsed “Testing and verification” section. I'd read the visible “What was audited” table and follow the individual proof links where the verdict depends on how the test ran.
