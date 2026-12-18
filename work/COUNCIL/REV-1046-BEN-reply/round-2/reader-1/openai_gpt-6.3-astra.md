1. The author fixed the benchmark tables in the PR description and added timings for two Qubes releases. They're investigating other sources of qubesd startup overhead separately.

2. The tables appeared as code for readers of the PR. The underlying performance problem and who it affects are not stated.

3. The description now compares before and after timings for loading `qubes.xml` on R4.4 and restarting qubesd on R4.3.2. The code change is not stated.

4. Not stated.

5. I'd check what the patch changes, how much time it saves relative to run-to-run variation, and whether each release was tested with the same configuration before and after.

6. “Written with AI assistance (Claude Opus 5.5 ran the new benchmarks and wrote the description edit and this reply, GPT 6.3 Astra cut both texts).”

7. Yes. I'd want to see the actual timings and understand why the two releases were measured using different operations.
