# Facts for the reply to ben-grande, QubesOS/qubes-core-admin#1000, thread 4946685083

His request (16 Dec):
- 4947095277: "Yes, it would be better to use `.rules`."
- 4947112519: "On the other hand, such check could be inside `Firewall.save`."

What changed in the revision:
- qubes/vm/dispvm.py on_domain_create_on_disk() now reads
  `if self.firewall.rules != qubes.firewall.Firewall(self).rules:`
  (before: `if self.firewall != qubes.firewall.Firewall(self):`). Same behaviour,
  the comparison is just spelled out. Amended into the fix commit; the test commit
  is unchanged.

What was not done, and why (one sentence in the reply):
- The check is not moved into Firewall.save(), because Firewall._expire_rules()
  (qubes/firewall.py:510-515) calls load() and then save(). Right after load() the
  rules in memory equal the ones on disk (an expired rule compares equal, because
  Rule.__eq__ compares api_rule, which is None once the rule has expired), so
  save() would skip the write. The expired rule would then stay in firewall.xml,
  and firewall-changed would not fire, so the net qube would keep enforcing it.
- Checked with a scratch run (not part of the PR): with the check in save(), after
  the expire time the rule was still in firewall.xml and firewall-changed was not
  fired; the stock code dropped it and fired the event.

Tone: answer him directly, two or three sentences, no thanks/praise opener, no
mechanics he did not ask for. Name _expire_rules() as the caller.
Disclosure line the lane adds afterwards: Written with AI assistance (...).
