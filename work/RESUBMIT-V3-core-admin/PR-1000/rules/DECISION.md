# DECISION: #1000 revision after ben-grande's review (thread 4946685083)

Request: 4947095277 "Yes, it would be better to use `.rules`."; 4947112519 "On
the other hand, such check could be inside `Firewall.save`."

Decision: compare `.rules` explicitly in DispVM.on_domain_create_on_disk()
(qubes/vm/dispvm.py:655). Leave Firewall.save() unchanged.

Why not save(): Firewall._expire_rules() (qubes/firewall.py:510-515) calls load()
and then save(). Rule.__eq__ compares api_rule (firewall.py:436-438), which is None
for an expired rule (firewall.py:386-389), so right after load() the rules in memory
always equal the rules on disk. A skip in save() would keep expired rules in
firewall.xml and would never fire firewall-changed, so the net qube keeps the
expired rule. Scratch run (expire_demo.py): stock drops the rule and fires the
event; with the skip, the rule stays and no event fires. admin.vm.firewall.Set
(qubes/api/admin.py:2373-2375) also relies on save() to re-arm the expire timer.
Details: FACTS-save.md.

Owner of the state: the disposable owns the moment its directory first exists
(domain-create-on-disk), and that is where the in-memory clone has to reach disk.
Firewall.save() stays the only writer.

Change: one line in the fix commit; the tests commit is unchanged.
- before (PR head 04f9be8b): `if self.firewall != qubes.firewall.Firewall(self):`
- after: `if self.firewall.rules != qubes.firewall.Firewall(self).rules:`
Behaviour is identical (Firewall.__eq__ at firewall.py:460-463 returns
self.rules == other.rules), so the live proof of the PR (proof page r3) still holds
and needs no new end-to-end run.

git diff --shortstat against base 54618967: before 2 files changed, 26 insertions(+);
after 2 files changed, 26 insertions(+). The size does not grow.

Commits (author faycalbaklouti, unsigned, no trailers; the publisher signs):
- 99466c34 Save firewall rules cloned from the disposable template (message unchanged; it
  still says "unless loading them from disk already gives the same rules")
- 9c1a42fd tests: firewall rules cloned for a disposable are saved (unchanged)
Tree: 4a031e1883fe1fc82abddb701e2534179a0dd2a3

Body: no sentence of body.md describes how the comparison is written, so the body
stays as posted.

Written by Claude Opus 5.5 (this lane, 16 Dec): the code change, FACTS-save.md, this file.
