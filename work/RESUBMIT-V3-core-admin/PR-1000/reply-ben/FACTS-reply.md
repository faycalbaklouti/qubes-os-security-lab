# Facts for the reply to ben-grande on QubesOS/qubes-core-admin#1000

skills loaded: qubes-description-quality, clear-human-communication 2026-12-16T13:45Z

## The question

ben-grande, inline review comment 4946685083, 16 Dec 2026 13:34 UTC, on `qubes/vm/dispvm.py` line 655 of the PR head 04f9be8b0c1f7d0fbd56b4de1dfc47d020bde8b0. The whole comment: "`isinstance`?"

The line, in `DispVM.on_domain_create_on_disk()`:

    if self.firewall != qubes.firewall.Firewall(self):
        self.firewall.save()

## What the line does (all at the PR head 04f9be8b)

1. The comparison is between two `Firewall` objects and compares their rules, not their type. `qubes/firewall.py:460-463`: `Firewall.__eq__` returns `self.rules == other.rules` when `other` is a `Firewall`, else `NotImplemented`. The class defines no `__ne__`, so Python 3 derives `!=` from `__eq__`.
2. `self.rules == other.rules` compares two lists element by element with `Rule.__eq__` (`qubes/firewall.py:436-439`), which compares the rules' `api_rule` strings. So two rule lists with the same rules in the same order are equal.
3. `qubes.firewall.Firewall(self)` loads this qube's rules from disk: the constructor calls `load()` (`qubes/firewall.py:446-453`), which reads `firewall.xml` from the qube's directory, or sets the default rule (accept everything) when the file is missing (`qubes/firewall.py:484-501`, `load_defaults()` at 465-467). It does not save, schedule a timer or fire an event.
4. `self.firewall` is the qube's in-memory `Firewall` (`qubes/vm/mix/net.py:777-780`). `DispVM.__init__` fills it with `self.firewall.clone(template.firewall)` (`qubes/vm/dispvm.py:442`), before the disposable's directory exists, so the cloned rules are only in memory.
5. Result: once the directory exists, the handler saves the cloned rules unless they equal what loading from disk gives. A disposable whose template has the default rules gets no `firewall.xml`, as on `main`.

## Decision on clarity

The line works as intended. Its `!=` between two `Firewall` objects can read as an identity or type check: the reviewer read it that way. Comparing `.rules` explicitly says what is compared without knowing `Firewall.__eq__`:

    if self.firewall.rules != qubes.firewall.Firewall(self).rules:

Same behavior (it is what `__eq__` does). The code is not changed now; the reply offers this form and leaves the choice to the maintainer.

## Models (for the disclosure)

Code read and facts checked by Claude Opus 5.5 (this lane, writer gate fallback while Fable access is constrained). The reply is drafted by prose_writer.py and gets one cut-only round with council.py.
