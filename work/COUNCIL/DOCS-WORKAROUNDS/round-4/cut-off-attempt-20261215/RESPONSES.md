# Round 4, first try (15 December 2026, 03:58 UTC, cut off): answers

This try judged the page and the record as Claude Opus 5.5 had revised them between 03:09 and 04:02 UTC. Only GPT 6.3 Astra answered before the lane stopped. The Gemini 4 Neon and Claude Fable 5.2 critics left only their work folders, so the round counts as not done and is run again as round 4.

The revisions of that span were redone from the pre-03:09 text (see `round-3/RESPONSES.md`). GPT's points below also hold for that text, so each is answered here against the page as it is now. Diff size against the base: `1694 insertions(+), 492 deletions(-)`.

## GPT 6.3 Astra

Blocking

1. Section 4 doesn't restore custom rules in the right place. Fixed. Saved rules are added again "one at a time and in their saved order. They come after the `drop` rule, which keeps the qube offline until you are done." Then "remove the `drop` rule with `qvm-firewall <named-dispvm> del --rule-no 0`", and check that the list matches the saved one. The case is marked as not tested.
2. Section 9's check can give a false pass. Fixed. Step 3 now says "Repeat the dom0 step and Terminals 1 and 2 of Step 1. Then, in Terminal 3, run only `sudo systemctl stop qubes-firewall`." After the check of the table it says "Then start the service again with `sudo systemctl start qubes-firewall`, and finish as at the end of Step 1."
3. Section 18.2 gives the wrong scope for the global setting. Fixed in the visible text. The check says a qube is safe if "its line says "not set" and the default of its GUI qube is `disabled`". It adds that the block prints the default of dom0, the GUI qube of every qube unless you use another interface qube. The global form applies to qubes "whose `guivm` is dom0", and "A qube whose windows another interface qube shows, such as `sys-gui`, follows the default of that qube instead." It stays marked as read from the source, not tested live.
4. Section 22 gives contradictory affected versions. Fixed from Advisory 55, whose header lists the tested revisions: "That covered release v0.8.1 of `codeberg.org/tasket/wyng-backup`. It also covered its `09alpha` development branch at commit `f2cf5bd566`, from 8 December 2026." The Permanent fix part keeps the maintainer's change apart from our patches and says "We haven't tested his change."
5. Section 24.5 can discard an existing policy and doesn't check `audiovm`. Fixed. Before the changes the reader writes down the `netvm` line of `sys-audio` and the `audiovm` line of each of the five qubes. If the policy file exists, the reader keeps a copy. The new Verify part checks every line for `-  None` and runs `qubes-policy-lint` on the file. The Undo puts the copy back, or deletes a file that didn't exist before. What was and wasn't tested is stated.
6. Section 17.2 turns an indication into a count. Fixed: "A high number shows that this boot has used many IDs. A low one doesn't rule that out, because the list leaves out domains that have already exited."

Non-blocking

1. 0A, the named-disposable exception after the command. Fixed. It now comes before the loop, "use that name in its place, here and in the Undo part", and the Undo says "set `kernelopts` of each qube you changed back". The disposable-template variant is marked as not tested.
2. 21.1 ordering, and the template shutdown in 21.2. Fixed. 21.1 says first where the steps go, and the restart paragraph starts "If you worked in a template or a disposable template, shut it down." 21.2 says "If you used the template, shut it down."
3. Section 8, the test order sentence. Fixed: "The test wrote the rule file before layer 1 and installed the service after it."
4. Section 9, the spare qube. Fixed: "Use a spare test qube that has only the default firewall rule, because the test ends by giving it that rule back."
5. 24.2, removing a new policy file and the backup first. Fixed: "Before you edit a policy file in dom0, keep a copy of it." comes before the first example, and the undo says "put the copy back, or delete a policy file that you created."
6. 24.5, the list of qubes before the first change. Fixed: "The steps concern `sys-audio` and five other qubes: sys-net, sys-firewall, sys-whonix, sys-usb and vault."
7. 0E, "these items get no Qubes security update, but the crashes can still be reached". Fixed: "The Qubes XSA tracker marks each advisory in the table below as not affecting the security of Qubes OS, so none of them gets a Qubes security update. That was its state on 15 December 2026." Then the DoS quote for the crashes, "XSA-545 is a read of PCI config space, not a crash" and "The table shows which configurations each advisory concerns."
8. Section 22, the check can't guarantee the next access. Fixed: "That checks the archive only as the storage presents it at that moment, and the storage can still swap it before the next command."
9. The record, line 53, gives a cause. Fixed: "No resolver was installed in `test-net`, and the client could not resolve `example.com`."
10. The record, lines 3 and 33, implies exact execution. Fixed. The record says "applied the workaround on the test qubes" and "In 8 and 21.2 the script wrote the file inside the VPN qube before it applied layer 1". Its "Not covered" part says "one Fedora template for both Whonix templates".
11. The record, line 3, repeats the heading below. Fixed: the sentence about four places is gone from the opening.
12. The preservation claim is too broad. Accepted for `SUMMARY.md`. It names the corrected inline commands of 24.4 (`passwd -S root user` and `findmnt -no OPTIONS /rw /home` split into one command per account and per mount) and of 23.2, with their sources. The inbound-link inventory is `ref/inbound-links.txt` in the lane folder (76 links).
13. The phone screenshot cuts the update command. Fixed: the sentence before it names `qubes-dom0-security-testing`, and the opening links the contents.
