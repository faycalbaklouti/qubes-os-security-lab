# Facts for the reply on QubesOS/qubes-core-admin#1046 (top-level comment, answers ben-grande)

## What ben wrote (issuecomment 7837353740, 18 Dec 10:14 UTC), verbatim
> Well, this seems like an easy change.
>
> Some tables of the description are rendered as code and not as markdown table.
>
> > Testing and verification
>
> This is using benchmarks from R4.3, not R4.4. You can do both on the table.
>
> ---
>
> Find other such cases that could speed up qubesd start and add them to separate PRs. Even if the mehtod is not slow, also
> consider that it may be called several times, as it was done for `__lt__` in this case.

## What was done (all in the PR description; the code is unchanged)
- Tables: two folds pasted the benchmark script's output, which is Markdown, inside code blocks, so GitHub showed three tables
  as code. They are now real tables.
- Both releases: the table in "Testing and verification" now has before and after columns for R4.3 and for R4.4.
  New for R4.4: the load of qubes.xml copies with 16, 116 and 316 qubes, in offline mode, in a nested R4.4 lab, main against
  this branch, the same way as the R4.3 bare-metal loads.
  New for R4.3: the qubesd restart until the Admin API answers, in a nested R4.3.2 lab, with packages built from release4.3
  with and without this commit, 316 and 116 qubes.
  The earlier numbers (R4.4 restarts in the nested lab, R4.3 loads on bare metal) stay in the table.
- The last paragraph: other places that slow down the qubesd start (including cheap methods that are called many times, like
  `__lt__` here) are being looked at; each goes in its own PR.

## Constraints
- Plain prose, a few short sentences, no list, no numbers (they are in the description), no dates or promises.
- Answer first. No thanks or helpdesk phrases.
- Last line: Written with AI assistance (<steps and models>). The steps: the new benchmarks, the description edit and this reply
  were done by Claude Opus 5.5; the description's changed parts and this reply were cut by the reviewing model named in
  the council record (GPT 6.3 Astra unless the record says otherwise).

## Hold fix 1 (18 Dec)
- The other startup cases are already open as our PRs QubesOS/qubes-core-admin#1049 (netvm loop check), #1050 (entry
  point groups read once) and #1051 (vms() sorts by a key, so loops over all qubes no longer call `__lt__` per
  comparison). The reply points to them instead of describing them as future work.
