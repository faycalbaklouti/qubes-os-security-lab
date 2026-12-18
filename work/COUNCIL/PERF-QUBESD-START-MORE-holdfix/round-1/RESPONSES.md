# PERF-QUBESD-START-MORE-holdfix, plan round 1: answers

Critic: openai/gpt-6.3-astra, 3 blocking and 4 non-blocking points. Author: anthropic/claude-opus-5-5.

Blocking:
1. #1049, "nothing with 16": accepted, with a rewording instead of a deletion. Restarts were measured only with 316
   qubes, and the 16-qube number is the import and load run (322 vs 324 ms). The sentence is now "With 316 qubes, this
   saves about 0.3 s of a 2.9 s restart. With 16 qubes, loading qubes.xml takes as long as before." Both numbers are in
   the Testing table. A maintainer with a small setup still sees that it doesn't gain anything. The diff check allows
   this one change. Sort key and entry points have no such mix: sort key's 0.4 s and 0.1 s are both restart rows, and
   entry points says plainly that the restart difference is within noise.
2. Rendering check: accepted. All three full bodies were rendered with GitHub's own renderer (POST /markdown, gfm,
   context QubesOS/qubes-core-admin), and the HTML is kept as body.holdfix.rendered.html. Every converted block is a
   table inside its own details fold: entry points 3 (4 columns x 2 rows, 9 x 4, 9 x 2), sort key 1 (4 x 5), netvm loop
   1 (4 x 2). Each has one delimiter per column and a blank line before it, and every rendered row equals its source
   row cell by cell. The Testing tables still render (3 columns). The other code blocks stay code.
3. Freshness of #1049: accepted. At about 13:36 UTC the live body's sha256 was c105c3bd, the one we posted. The issue had 0
   comments, and updated_at was 13:28:47Z, its creation time, so nothing has been quoted or edited. The item tells the
   executor to compare the live body with c105c3bd again just before the edit, and to stop on any difference.

Non-blocking:
- "Only place that shows the host was quiet": accepted for the record. The column is dom0 load before each run. The
  PR texts already say "dom0 load before a run", and the plan's wording doesn't go out.
- Command span: accepted. The bodies keep their existing introduction, which names `summarize2.py`. No invocation is
  added.
- Scope: as listed. #1046 is left to REV-1046-BEN-20261218.
- Review and publication: each final body is reviewed in full with its title in prose round 2 of its own item. That
  includes the sort key test_120 clause and the #1049 sentence. D6 runs last and the body hashes are refreshed. The
  disclosure stays: it names every writer (Claude Opus 5.5) and reviewer (GPT 6.3 Astra), and this fix adds no other
  model.

Choice: A, with corrections 1 to 3.
