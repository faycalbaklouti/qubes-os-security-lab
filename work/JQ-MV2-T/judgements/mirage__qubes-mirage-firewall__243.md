# Judgement: mirage/qubes-mirage-firewall#243 test-result comment (item MV2-T-mirage-firewall-243-comment)

Live state read 16:49Z: open, head 9a2b99ed (the tested head), 0 comments, 0 reviews; palainp's body asks "would you mind to check whether this pull request correctly resolves #238 in your case?".

What a maintainer needs first: yes or no for his case. Line 1 says it: point 1 of #238 is fixed, main still forwards. Point 2 is his separate PR; the comment doesn't argue about it.
Proof visible: a 4-row main/#243 table and 5 verbatim capture lines; every visible trace line appears verbatim in the folds (checked). Three folds, one per distinct run (UDP rules, TCP rules, regression). Proof permalink 243.md answers 200 logged out.
Claims checked against e2e/fw/summary.json: C-normal, D-dnsonly, P-ports, B-dnsup, E-dnsup equal on main and #243; reload.txt equal; A/AT comb equal to #243; root-server sentence backed by A-238udp-main flows (13 root-server addresses on main, only 10.139.1.1/.2 on #243).
Changed: split one 48-word setup sentence; put the root-DNS observation in its own paragraph, apart from the regression list.
Kept: the throwaway test-qube names (e2e-mv2t-*) inside the folded verbatim traces, because they match the linked raw logs and carry no host, IP or account data.
