# mirage/qubes-mirage-firewall#242 (judgement, CL-other)
First two lines: clear (two rules.ml bugs let traffic through). Table is good.
Problem: 12 trace blocks, each ~60% firewall-console boot noise; decisive packet lines only inside folds; stock regression runs duplicate PR ones.
Applied: visible 8-line verbatim excerpt of the netvm capture (stock leaks vs PR); traces reduced to 4 blocks
(#238 before+after, #239 before+after, regression with this PR, versions), each run cut before the firewall console
with a link to the full file; stock regression runs linked only. All prose, caveats, versions, untested scope unchanged.
