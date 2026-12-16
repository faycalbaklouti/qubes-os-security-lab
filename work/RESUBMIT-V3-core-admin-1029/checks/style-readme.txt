WARN models-line: the per-step model list belongs on the proof page, not in the body
INFO title: no --title given; title checks skipped
INFO words: 2077 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN W12 possessive: [high] line 3: "The emulated NIC's traffic goes through the stubdomain's vif, which..." -> keep one; turn the rest into `of` phrases or compounds
WARN S6 dash_semicolon: [high] line 3: ";" -> end the sentence at the semicolon
WARN S6 long_sentence: [high] line 3: "The two changes here make libxl remove and add the stubdomain's vif..." -> split after the main clause; one proposition per sentence
WARN W12 possessive: [high] line 3: "The two changes here make libxl remove and add the stubdomain's vif..." -> keep one; turn the rest into `of` phrases or compounds
WARN S6 long_sentence: [high] line 5: "Result: with both changes, the traffic of a running HVM on its emul..." -> split after the main clause; one proposition per sentence
INFO S3 agentless_passive: [low] line 5: "is cut" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 5: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 5: "is cut" -> name the actor as subject: `qubesd removes the rule`
WARN S6 long_sentence: [high] line 19: "A bare-metal Qubes OS 4.3.2 host (KSM off; the test is functional, ..." -> split after the main clause; one proposition per sentence
WARN S6 dash_semicolon: [high] line 19: ";" -> end the sentence at the semicolon
WARN S11 parenthetical: [high] line 19: "The packages were built the way they ship: xen 4.19.6-7 with `rpmbu..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 19: "The packages were built the way they ship: xen 4.19.6-7 with `rpmbu..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 19: "The packages were built the way they ship: xen 4.19.6-7 with `rpmbu..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 19: "were built" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 19: "The stock packages are the signed ones from the Qubes repository (`..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 19: "The stock packages are the signed ones from the Qubes repository (`..." -> split after the main clause; one proposition per sentence
WARN S6 dash_semicolon: [high] line 19: ";" -> end the sentence at the semicolon
INFO S2 heavy_subject: [low] line 19: "a stock rebuild of xen (dist tag `.stock`)" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 19: "was built" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 19: "were reinstalled" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 21: "Throwaway qubes, named by role here (the logs carry their unique na..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 21: "Throwaway qubes, named by role here (the logs carry their unique na..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 21: "Throwaway qubes, named by role here (the logs carry their unique na..." -> name the behaviour in words; keep one identifier
WARN W12 possessive: [high] line 21: "Throwaway qubes, named by role here (the logs carry their unique na..." -> keep one; turn the rest into `of` phrases or compounds
WARN S6 dash_semicolon: [high] line 21: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 23: ";" -> end the sentence at the semicolon
INFO S2 heavy_subject: [low] line 23: "an nftables counter per sending qube in each net qube" -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 long_sentence: [high] line 23: "After each change the test records `xl network-list` of the guest a..." -> split after the main clause; one proposition per sentence
WARN W12 possessive: [high] line 23: "After each change the test records `xl network-list` of the guest a..." -> keep one; turn the rest into `of` phrases or compounds
INFO S2 heavy_subject: [low] line 23: ", the stubdomain's `device/vif` xenstore entries, the routes and ne..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 23: "Scripts: `scripts/` (`run.sh` runs the arms under the host's test l..." -> name the behaviour in words; keep one identifier
WARN S11 parenthetical: [high] line 29: "The xen packages of this run were built from the patch one review r..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 29: "The xen packages of this run were built from the patch one review r..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 29: "The xen packages of this run were built from the patch one review r..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 29: "were built" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 29: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 29: ";" -> end the sentence at the semicolon
WARN S11 parenthetical: [high] line 40: "The same scenario with `test-hvm-full` (full stubdomain image) and ..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 40: "The same scenario with `test-hvm-full` (full stubdomain image) and ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 65: "Both changes (`logs/run1/repro-fix/dom0.log`; `net-a` is domid 4290..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 65: ";" -> end the sentence at the semicolon
WARN S11 parenthetical: [high] line 83: "The DHCP server in the stubdomain keeps serving the gateway address..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 83: "The DHCP server in the stubdomain keeps serving the gateway address..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 83: "The DHCP server in the stubdomain keeps serving the gateway address..." -> name the behaviour in words; keep one identifier
WARN W12 possessive: [high] line 83: "The DHCP server in the stubdomain keeps serving the gateway address..." -> keep one; turn the rest into `of` phrases or compounds
WARN W12 possessive: [high] line 83: "`net-a`'s" -> use a compound or `of`: `qubesd's handler` -> `the handler in qubesd`
WARN S6 dash_semicolon: [high] line 83: ";" -> end the sentence at the semicolon
INFO S2 heavy_subject: [low] line 83: "Pinging that gateway address itself through the new net qube" -> start with a short subject; move the detail after the verb or into its own sentence
WARN S11 parenthetical: [high] line 87: "The xen packages of this run were built from the shipped patch (`bu..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 87: "The xen packages of this run were built from the shipped patch (`bu..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 87: "were built" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 87: ";" -> end the sentence at the semicolon
WARN S11 parenthetical: [high] line 87: "The run repeats every arm that depends on libxl: the stock packages..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 87: "The run repeats every arm that depends on libxl: the stock packages..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 87: "Every result of run 1 repeats; the scenario that run 1 got wrong" -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 dash_semicolon: [high] line 87: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 87: "is corrected" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 96: "Must keep working, both changes: `test-pv` and `test-pvh` follow ea..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 96: "Must keep working, both changes: `test-pv` and `test-pvh` follow ea..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 96: "Must keep working, both changes: `test-pv` and `test-pvh` follow ea..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 96: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 96: ";" -> end the sentence at the semicolon
INFO S2 heavy_subject: [low] line 96: "`test-hvm-full` on its emulated NIC: 21 in `net-a` before, 0 and 21..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN S11 parenthetical: [high] line 96: "The two HVMs left running under the stock packages: `test-hvm` (stu..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 96: "The two HVMs left running under the stock packages: `test-hvm` (stu..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 96: "The two HVMs left running under the stock packages: `test-hvm` (stu..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 96: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 96: ";" -> end the sentence at the semicolon
WARN S11 parenthetical: [high] line 98: "HVMs started without a net qube (corrected scenario): the guest has..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 98: "HVMs started without a net qube (corrected scenario): the guest has..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 98: "HVMs started without a net qube (corrected scenario): the guest has..." -> name the behaviour in words; keep one identifier
WARN W12 possessive: [high] line 98: "HVMs started without a net qube (corrected scenario): the guest has..." -> keep one; turn the rest into `of` phrases or compounds
WARN S6 dash_semicolon: [high] line 98: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 128: "were reinstalled" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 132: "A Windows guest; the MiniOS stubdomain (not installed on the host, ..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 132: "A Windows guest; the MiniOS stubdomain (not installed on the host, ..." -> split after the main clause; one proposition per sentence
WARN W12 possessive: [high] line 132: "A Windows guest; the MiniOS stubdomain (not installed on the host, ..." -> keep one; turn the rest into `of` phrases or compounds
WARN S6 dash_semicolon: [high] line 132: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 132: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 132: "is removed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 132: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 132: "was reviewed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 132: ";" -> end the sentence at the semicolon
WARN W11 identifier_density: [high] line 136: "The three commit messages and both branches pass the mechanical che..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 136: ";" -> end the sentence at the semicolon
WARN W11 identifier_density: [high] line 137: "The patch applies to Xen 4.22.0's `libxl_nic.c`, `libxl_dm.c` and `..." -> name the behaviour in words; keep one identifier
WARN W12 possessive: [high] line 137: "The patch applies to Xen 4.22.0's `libxl_nic.c`, `libxl_dm.c` and `..." -> keep one; turn the rest into `of` phrases or compounds
WARN S6 dash_semicolon: [high] line 137: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 138: ";" -> end the sentence at the semicolon
WARN S11 parenthetical: [high] line 140: "Models used: finding by users in QubesOS/qubes-issues#6829, design,..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 140: "Models used: finding by users in QubesOS/qubes-issues#6829, design,..." -> split after the main clause; one proposition per sentence
WARN S6 dash_semicolon: [high] line 140: ";" -> end the sentence at the semicolon
WARN S6 long_sentence: [high] line 142: "Written with AI assistance: users reported the bug, and AI models w..." -> split after the main clause; one proposition per sentence
result: 0 failures, 77 warnings
