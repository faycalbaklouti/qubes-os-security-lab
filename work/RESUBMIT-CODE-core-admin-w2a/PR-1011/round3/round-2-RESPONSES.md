# Responses, round 2 (patch), QubesOS/qubes-core-admin#1011

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (0 blocking), ai-gateway/gemini/gemini-4-neon
(1 blocking), anthropic/claude-opus-5-5 (1 blocking). All three chose option B, a check when the qube starts.

The branch is rebased onto main a9419362. The commit is 39d534652dfdd28f9a80beea9554770571037a8c, tree
0b14d66f31a8bc8c00b91d2e36c9c2d473f75d4a. (The package of the live run was built from 8c8eced0, which has the
same tree: after the run I changed one sentence of the commit message, about disposables.)

`git diff --shortstat` against the base: before this round `2 files changed, 43 insertions(+)` (17 non-test
lines, 26 test lines), after it `2 files changed, 47 insertions(+)` (24 non-test lines, 23 test lines). The PR
head it replaces has 1093 insertions and 31 deletions. The non-test part grew by 7 lines for one reason: the
check is now a handler of its own, with its decorator, signature and docstring, instead of lines inside an
existing handler (Neon's blocking point, outcome (a): fixed in the owner of start refusals, no new branch). The
loop itself got shorter, from two nested loops to one condition.

## Blocking points

| Critic | Point | Answer |
|---|---|---|
| Neon B1 | A refusal in `domain-pre-spawn` comes after the net qube was started, memory was requested and storage was started, and the `storage.stop()` that follows commits the volumes and can drop an older revision. The repository's start refusals are `domain-pre-start` handlers. It proposes one helper called from both events. | Accepted for the place, not for the second call. The check is now a `domain-pre-start` handler on `NetVMMixin`, beside the three existing refusals (`DVMTemplateMixin`, the backup-restore and PCI extensions), so a refused start prepares nothing. The live run shows the refused qube's volume revisions unchanged. I did not add the second call in `on_pre_spawn()`. On main, `start()` sets the qube's state to "Transient" before it fires `domain-pre-start`, and the check asks `is_halted()`, so of two starts of qubes that libvirt knows, the second one sees the first as not halted and is refused. What remains is two qubes that libvirt doesn't know yet (never started) when both start at the same moment: main reports "Halted" for such a qube until its domain is defined. A second call site for that would be a new branch for a failure that nothing reproduced on a build of main (C3.8 (b)); it is in the tracker note with the two live cases (`netvm` and `ip` changed on a running qube). On 4.3 the power state comes from libvirt alone, so there two starts at the same moment can both pass; the live run on the 4.3.53 backport shows that, and FACTS.md states it. |
| Opus B1 | The check also refuses a second disposable of a template with a manually set IP, and nobody looked at it, including preloaded disposables | Accepted. I read the code: `ip` is copied to each disposable (`DispVM.__init__` clones every set property), and after a failed start nothing re-triggers preloading by itself (`remove_preload_from_list()` only edits the list; the next preload attempt comes with the next request or setting change). I ran it live on the 4.3.53 backport: two `qvm-run --dispvm` and `preload-dispvm-max=2` on a disposable template with a manually set IP, with and without the commit (proof folder). A second disposable is refused while the first runs. Two preloaded disposables that qubesd starts at the same moment both start, with and without the commit: that is the limit about starts at the same moment. So the commit body now says: "A disposable template's manually set IP goes to its disposables as well, so a second disposable is refused while the first one runs." |

## openai/gpt-6.3-astra, non-blocking

| Point | Answer |
|---|---|
| `mock_qdb.write.assert_not_called()` misses the `rm()` before the first write | No longer applies: the check runs at `domain-pre-start`, before `on_pre_spawn()` touches QubesDB at all, and the test no longer needs a QubesDB mock. |
| The unit log is not the installed-package run; check starts at the same moment before claiming them | Done on the 4.3.53 backport: the installed-package run with the stock, patched and stock packages, and two starts at the same moment as a recorded case. No text claims that case as covered. |
| "A netvm", "on the same netvm" use the property name for the qube | Kept in the commit message: this repository's commit messages say "netvm" (34 commits by people since Dec 2024 use it, none says "net qube"). FACTS.md uses "net qube" for the description, as the glossary does. |
| Sentence 2 separates subject and verb with the example | Rewritten: "When a second qube with the same address starts on that netvm, its rules replace those of the running qube. The running qube then has the new qube's firewall. The usual way to get there is a clone of a qube with a manually set IP." |
| "Refuse such a start." repeats the subject | Deleted. |
| The 11 Dec reply promises more than this revision does | In FACTS.md: the reply says that the revision only refuses the start, and the description names the limit. |

## anthropic/claude-opus-5-5, non-blocking

| Point | Answer |
|---|---|
| Sentence with a long subject; say what the replaced rules do; "Refuse such a start" | Rewritten as above; the effect is its own sentence. |
| The inner loop also compares IPv4 with IPv6, and the `raise` sits four levels deep | Fixed: one condition, `vm is not self and addrs & {vm.ip, vm.ip6} and not vm.is_halted()`, with the qube's own addresses read once before the loop. The message no longer carries the address, so nothing has to find out which one matched: "Another running qube on <net qube> has the same IP address". |
| The `for prop, value in ...` loop with `setattr`/`delattr` is hard to follow | Fixed: two `subTest` blocks that set the properties directly. |
| The live proof is not among the inputs | It is now, for the tree of this round. |
| A second qube can pass in the moment before the first is defined in libvirt | In the tracker note, as the critic says, and in FACTS.md under limits. |
| The 11 Dec comment can't be edited | Left as it is; the reply corrects it. |

## ai-gateway/gemini/gemini-4-neon, non-blocking

| Point | Answer |
|---|---|
| IPv4 compared with IPv6, and `ip6` looked up on every connected qube even when this qube has none | The comparison is now a set intersection of this qube's addresses with the other qube's two addresses. It still reads both addresses of each connected qube once. That is one feature lookup per connected qube at a start; `reload_connected_ips()` does the same pass at `domain-pre-spawn`. I kept the single condition. |
| The test never exercises the skip of the qube itself, relies on the mock's state between subtests, and doesn't check that the message omits the other qube's name | The first is fixed: `is_halted` is patched for every qube, so without the skip the first call in the test already raises. The second is gone with the QubesDB mock. The third is not added: it would pin the wording of a message in a test. The name is not in the format string. |
| Commit body: long subject, repeated sentence | Rewritten, see GPT. |
