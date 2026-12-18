I fixed the tables that rendered as code. The table in "Testing and verification" now has before and after columns for R4.3 and R4.4. I added qubes.xml load times from a nested R4.4 lab and qubesd restart times from a nested R4.3.2 lab.

I opened separate PRs for the other qubesd startup costs: #1049, #1050 and #1051. #1051 avoids the repeated `__lt__` calls when iterating over all qubes.

Written with AI assistance (Claude Opus 5.5 ran the new benchmarks and wrote the description edit and this reply, GPT 6.3 Astra cut both texts).
