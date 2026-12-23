# QSC43-03 spot-check results

Reviewed all 30 assigned functions: 18 `agree`, 9 `clean-with-note`, and 3 `missed-defect`.

The missed defects are a file replacement that can report failure after changing the destination, a firewall query that can abort for a destination without a firewall, and a failed block-device detach that can leave the attachment cache out of sync.

[SPOTCHECK.md](SPOTCHECK.md) has the findings and source citations. [SPOTCHECK.tsv](SPOTCHECK.tsv) has one verdict per input row, in input order. This was a static review; no tests or live Qubes operations were run.
