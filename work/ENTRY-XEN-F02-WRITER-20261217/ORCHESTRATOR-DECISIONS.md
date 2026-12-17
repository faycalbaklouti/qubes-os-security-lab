# Orchestrator decisions for ENTRY-XEN-F02-WRITER-20261217

- 2026-12-17T22:02Z FINDING-02's verification doesn't count yet: the finder ran on Gemini (refusal fallback) and the Gemini verifier's live run on perf2bm was invalidated (its domains were destroyed by another lane's test at 21:25:34Z). A Claude verifier, ENTRY-XEN-20261217-ver2, re-verifies it live on Xen 4.22. Use its proof folder and verdict, not the first verifier's; don't queue the mail before ver2's STATUS confirms FINDING-02, and name ver2 in the models record.
