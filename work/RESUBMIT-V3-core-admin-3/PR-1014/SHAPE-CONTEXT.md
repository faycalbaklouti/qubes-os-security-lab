Context for the shape round on QubesOS/qubes-core-admin#1014 (written by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-3).

Tree under review: 6481b6cfc5c12111088e94703c57c7fae01bc475 on main 54618967 (main is now fb2b66d8; nothing in between touches these files). It replaces the PR's head 2e89e6fd (one commit, +63 -1): the two handlers and the audio filter entry are the PR's, with reworded comments, and the tests are smaller (29 lines instead of 46, reusing the fixture's appvm_alt). Two commits: the fix, then the tests.

Symptom: a new disposable keeps the guivm-* or audiovm-* tag of the system default when its disposable template uses another GUI or audio qube, or none. The GUI and audio extensions set the tags on domain-init; DispVM.__init__ copies the template's properties afterwards with clone_properties(), which fires clone-properties but no property-set event. Policy rules for the tag then match the disposable (shipped GUI-domain policy grants by @tag:guivm-<name>).

Owner: GUI.on_property_set() and AUDIO.set_tag_and_qubesdb_entry() set and remove these tags; the new clone-properties handlers call them. The audio extension filters QubesDB updates on domain-init and domain-load because vm.is_running() is not available yet; clone-properties joins that list for the same reason.

An earlier shape round on this tree was clean (COUNCIL/RCW2B-1014 round 4). style-check --kind shape now: 0 failures, 0 warnings.
