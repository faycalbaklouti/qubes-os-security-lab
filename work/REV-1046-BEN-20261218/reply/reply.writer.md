I updated the description. The tables that showed up as code are now real tables. The table in "Testing and verification" now has before and after columns for R4.3 and for R4.4. For R4.4, I added qubes.xml loads in a nested R4.4 lab. For R4.3, I added qubesd restarts in a nested R4.3.2 lab. Both were measured the same way as the existing numbers, and the code is unchanged.

I'm looking at other places that slow down the qubesd start, including cheap methods that are called many times like `__lt__`. Each one gets its own PR.

Written with AI assistance (new benchmarks, description edit and this reply by Claude Opus 5.5; changed parts of the description and this reply cut by GPT 6.3 Astra).
