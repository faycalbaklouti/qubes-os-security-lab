# Facts for the PR body: QubesOS/qubes-core-admin, branch faycalbaklouti:qubesd-startup-lookups, base main (fb2b66d8)

Every fact below is from the final tree 12a7c7a7 (head 2e8bd660), the proof page (PROOF_URL) or ben-grande's words.
Write only what is marked V in the visible text; T goes in the bold Testing and verification spoiler; F in the plain
folds below it, each fold starting with its command.

## Reader
Ben Grande, who asked for this PR on #855 (17 Dec), and Marek, who merges. Both know qubesd. Visible text: what is
slow, why, what the change does, and why UUID lookups are left as they are. No Qubes basics, no test narration in the
visible text. Title: "Look up qubes by name without sorting them [perf:low]" (the commit subject plus the tag).

## What is slow on main (V)
- Every lookup of a qube by name (`app.domains[name]`) and every `in` check on `app.domains` iterates over the
  collection, and iterating sorts all qubes with `__lt__` first. `__lt__` itself is cheap; the number of calls is not.
- Loading qubes.xml makes about ten such lookups per qube (1,152 with 116 qubes, 3,152 with 316, offline load), for
  example to find dom0 as each qube's default guivm and audiovm. With 316 qubes, one load in qubesd sorted all qubes
  4,089 times and called `QubesVM.__lt__` 1,187,865 times.
- Every Admin API call also looks up its source and destination qube by name (`decode_vm()`).

## What the change does (V)
- The name branch of `VMCollection.__getitem__` and `VMCollection.__contains__` scan `self._dict.values()` instead of
  the sorted collection. Names are unique (`add()` refuses a second qube with the same name), and the answer of `in`
  doesn't depend on the order.
- Lookups by UUID or by qube object still go through the sorted collection: `add()` doesn't refuse a duplicate UUID,
  so a scan in another order could return another qube.
- Iteration over `app.domains` keeps its order (dom0 first, then by name).

## Testing and verification spoiler (T)
- Table first, medians with min-max:
  | | main | this PR |
  |---|---|---|
  | qubesd restart until the Admin API answers, 316 qubes (40 runs per arm) | 2860 ms (2720-3002) | 2415 ms (2326-2580) |
  | qubesd restart until the Admin API answers, 116 qubes (40 runs per arm) | 1221 ms (1185-1311) | 1149 ms (1094-1296) |
  | load of qubes.xml on bare metal, 316 qubes (50 loads per arm) | 2541 ms (2505-2614) | 2015 ms (1983-2069) |
  | load of qubes.xml on bare metal, 116 qubes (50 loads per arm) | 813 ms (777-853) | 736 ms (713-790) |
  | load of qubes.xml on bare metal, 16 qubes (50 loads per arm) | 125 ms (116-140) | 123 ms (117-146) |
- Restart: Qubes OS 4.4 (R4.4 devel weekly ISO of 6 Dec, updated from current-testing), nested in QEMU/KVM with KSM
  off on the host and in dom0; qubes-core-dom0 built from main fb2b66d8 and from this branch with the repository's spec,
  installed with rpm, sessions interleaved (main, this PR, main, this PR), 3 untimed and 20 timed restarts per session;
  all qubes known to libvirt (started once before), 4 running. "Until the Admin API answers": `systemctl restart qubesd`,
  then `qvm-ls --raw-list` until it succeeds. The stop (qubes.xml saved by the old qubesd) is about 0.16 s in both arms.
- Bare metal: Qubes OS 4.3.2, KSM off; a copy of qubes.xml with 16, 116 or 316 qubes (clones of one AppVM, in the order
  qubesd writes them) loaded in offline mode in a new process; release4.3 with and without this commit, which applies
  cleanly there (VMCollection is the same on release4.3); 5 alternating rounds of 10 loads per arm and size. The host
  ran other work at the same time (load average about 2 on 6 CPUs).
- Sorts per load with this PR: 2 instead of 3,154 offline with 316 qubes (the two loops of `load()`); 1,239 instead of
  4,089 in qubesd, where the rest come from loops over all qubes and from lookups by qube object. With 116 qubes in
  qubesd: 439 instead of 1,489.
- 116-qube restart A/B ran after the 316-qube one, with 200 qubes removed; same method.
- A lookup by name with 316 qubes: 183 us before, 41 us after (in-process, lab).
- Behaviour, each of the four sessions with 316 qubes: `qvm-ls` output (name, class, label, template, net qube of all
  316 qubes) identical; qubes.xml as written on stop identical apart from the order of tags, which comes from a set and
  differs between runs of main too; `qvm-check` and `qvm-prefs` lookups identical; one qube started, ran a command and
  shut down; no tracebacks in the qubesd journal.
- Integration tests, with each package installed and qubesd stopped, 116 qubes: four tests of qubes.tests.integ.basic
  that create qubes and refuse a second qube with a taken name (TC_00_Basic test_000_qubes_create and
  test_100_qvm_create, TC_01_Properties test_020_name_conflict_app and test_021_name_conflict_template) pass on main
  and with this PR.
- Unit tests: the new test fails on main, passes with the fix and fails with it reverted; the whole suite in the CI
  container fails on the same 139 tests on main and here (pools, loop devices and entry points the container lacks);
  black, pylint and mypy give the same output as on main.
- Not tested: a qubesd restart on bare metal (the bare-metal check is the load of qubes.xml, in offline mode, on R4.3).
- Proof page: PROOF_URL.

## Decisive lines for the plain folds (F)
- Restart fold: `python3 summarize.py <proof folder>` table rows for the lab A/B (316 and 116).
- Bare-metal fold: the summarize rows for the bare-metal A/B.
- Unit fold: three-arms lines (main: AssertionError, FAILED; fix: 1 passed; reverted: FAILED) and the suite totals
  (main: 103 failed, 983 passed, 126 skipped, 3 xfailed, 36 errors; this PR: 103 failed, 985 passed, the same 139
  failing tests).

## Trailer
- "Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899."
- Disclosure sentence: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests;
  GPT 6.3 Astra reviewed the plan and the tree's shape (and cuts this text in the council round); nothing was checked
  by hand.
