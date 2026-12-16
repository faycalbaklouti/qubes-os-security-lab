# FACTS-save.md: should the "unchanged" check move into Firewall.save()?

Context: ben-grande on QubesOS/qubes-core-admin#1000, thread of 4946685083:
4947095277 "Yes, it would be better to use `.rules`." and 4947112519 "On the
other hand, such check could be inside `Firewall.save`."

Code read at the PR head 04f9be8b (base 54618967). qubes/firewall.py and
qubes/api/admin.py are byte-identical on origin/main fb2b66d8 (git diff
--stat shows only our dispvm.py hunk), so the line numbers hold on both.

## What Firewall.save() does (qubes/firewall.py:517-560)
- Builds a version 2 XML tree from self.rules and skips rules whose expire time
  has passed (firewall.py:525-528).
- Writes firewall.xml through qubes.utils.replace_file, mode 0664
  (firewall.py:541-548).
- Fires "firewall-changed" on the qube (firewall.py:552). The listener
  NetVMMixin.on_firewall_changed (qubes/vm/mix/net.py:757-762) calls
  netvm.reload_firewall_for_vm(), which rewrites the rules in the net qube's
  QubesDB.
- Arms a timer for the nearest future expire time:
  loop.call_later(..., self._expire_rules) (firewall.py:554-560). Firewall.load()
  arms no timer (firewall.py:484-501).

## Callers of save() outside the tests
1. Firewall._expire_rules (firewall.py:510-515): self.load(), then self.save().
   It relies on save() writing and firing: the comment says "this will both save
   rules skipping those expired and trigger QubesDB update".
2. admin.vm.firewall.Set (qubes/api/admin.py:2373-2375): assigns the new rules,
   then save(). It relies on save() for the write, the QubesDB refresh and the
   expire timer.
3. DispVM.on_domain_create_on_disk (qubes/vm/dispvm.py:655-656, added by this PR).
4. Tests: qubes/tests/firewall.py:497, 513, 553, 591; integration tests in
   qubes/tests/integ/network.py and network_ipv6.py set rules, then save().

## Why the check cannot move into save()
- Rule.__eq__ compares api_rule (firewall.py:436-438), and api_rule is None for
  an expired rule (firewall.py:386-389). Right after load() in _expire_rules,
  the rules in memory equal the rules on disk, expired one included. A
  "skip when self.rules == Firewall(self.vm).rules" check in save() therefore
  returns early on every expiry.
- Scratch run (not committed; /srv/lanes/RESUBMIT-V3-core-admin/scratch/expire_demo.py
  on aws2): a rule with expire = now + 2 s plus a drop rule, save(), wait 3 s,
  call _expire_rules() with fire_event mocked:

      stock expired rule still in firewall.xml: False | firewall-changed fired: True
      skip-in-save expired rule still in firewall.xml: True | firewall-changed fired: False

  So with the check in save(), the expired rule stays in firewall.xml and the
  net qube's QubesDB is never refreshed: the net qube keeps enforcing a rule the
  user set to expire.
- test_006_auto_expire_rules (qubes/tests/firewall.py:573-591) still passed with
  the check in save(), because it assigns fw.rules = rules and then calls
  rules.pop(2), which changes both lists; it cannot catch this.
- Secondary: admin.vm.firewall.Set with unchanged rules re-arms the expire
  timer, which is the only way to re-arm it after a qubesd restart, since load()
  arms none. A skip would drop that too.

## What the comparison in dispvm.py does
- Firewall.__eq__ (firewall.py:460-463) returns self.rules == other.rules for
  another Firewall, so `self.firewall != qubes.firewall.Firewall(self)` and
  `self.firewall.rules != qubes.firewall.Firewall(self).rules` give the same
  result. Firewall(self) loads this qube's rules from disk, or the default accept
  rule when there is no firewall.xml (firewall.py:446-453, 484-501).
- So the revision only spells out .rules, as ben asked; behaviour is unchanged
  and the live proof of the PR still holds.

## Decision
Spell out `.rules` in dispvm.py on_domain_create_on_disk(); leave save() as it
is. One-sentence reason for the reply: a check inside save() would also skip the
save() in Firewall._expire_rules(), which runs right after load(), so expired
rules would stay in firewall.xml and in the net qube.
