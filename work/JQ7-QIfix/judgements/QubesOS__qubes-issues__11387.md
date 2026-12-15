# QubesOS/qubes-issues#11387 (judge JQ7-QIfix, 12 Dec)
- Body's "fails closed" matches the live bare-metal gentoo-minimal NetVM run (stock: client vif DOWN, 0 packets). The harness's "FIREWALL FAIL-OPEN" label is wrong: visible "Corrected 12 Dec" note above the table and in the fold's summary line.
- The 5-row live table is what a maintainer needs: it is visible; the key capture lines are folded. The important new fact (PR #41 + conntrack-tools without python-daemon leaks 3 ICMP + 4 TCP SYN) is stated plainly, with PR #41 being updated to add both deps.
- Expected behavior now names the runtime deps; step 3 and an Actual line added for the ebuild part.
- Caveats kept visible: R4.2 2023 template on 4.3.2 dom0, PYTHON_COMPAT change, no current-tree template, rollback not re-run live, dom0 PR build during run.
- Old harness fold kept (verbatim, eclass evidence). 6 headings kept, AI line last.
