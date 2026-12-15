# Round 3: responses (series and private report)

Round 3 is incomplete (see SUMMARY-NOTE.md): only Claude Opus 5.5 answered. Every point of that critique is answered
here. The revisions were written by Claude Opus 5.5 in a turn that Claude Fable 5.2 declined (refusal fallback); the
code did not change (tree 98b668852664061090841570457d85315d3df091 before and after; `git diff --shortstat` against
41ffdc2844dc: 1 file changed, 34 insertions(+), 16 deletions(-), unchanged).

## Blocking

1. Literal `<PROOF_URL>` in the cover letter. Accepted, with one change to the proposed fix. Lanes have no
   credentials, so the proof folder is published by the judge, and its commit permalink exists only after that. The
   placeholder therefore stays, and both readers of the text are told what to do with it. The private report's
   temporary section (step 1) tells the reporter to replace it with the commit permalink of the published proof
   page, or to delete "Results:" and the placeholder if there is none. The queue item tells the judge the same, the
   way other queue items handle it (EXP-11352-ORDER: "<PROOF_URL> = the commit permalink of its README.md"). The
   placeholder now sits alone on the line after "Results:", so the replacement leaves a URL line that mail clients
   don't break. The proof folder has no test script and no command lines (public/: README.md, patches/, results/,
   builds/).
2. Build claim without evidence. Fixed with evidence. Two build runs, both now in the proof folder:
   - `builds/w1-igb-dir.txt`: the igb directory alone, `make W=1 drivers/net/ethernet/intel/igb/`, at the base and
     after each patch, under allmodconfig (`CONFIG_IGB=m`) and allyesconfig (`CONFIG_IGB=y`), both with
     `CONFIG_WERROR=y` and `CONFIG_PCI_IOV=y`. The igb objects were deleted before each build. Every build: rc=0,
     no compiler output, `igb_main.o` built.
   - `builds/w1-full.txt`: full-tree `make -k W=1` builds, base and after each patch, same two configurations. The
     tree has 178 (allmodconfig) and 180 (allyesconfig) error lines from other code at the base; each patch adds no
     line (`new_lines_vs_stock=0`), no line mentions igb, and `igb_main.o` is rebuilt in each step.
   The cover letter now says: "W=1 builds of the igb directory under allmodconfig and allyesconfig show no warnings,
   before the series and after each patch."

## Non-blocking

3. Opening and table imply that the VF stops receiving the PF's frames. Fixed. The opening now says only that the
   guest can take the PF's receive address entry, so that the PF stops receiving frames for its own address
   (", and gets those frames itself" is cut). The table has a row "the guest gets them too: 3/3 before, 3/3 after",
   and the sentence after the table says why (the emulated 82576 delivers to every pool with an entry) and points to
   question 1.
4. "The guest needs a VF whose MAC..." Fixed with the proposed wording: "It needs no privilege on the host, only a
   VF whose MAC the host hasn't set, which is the default."
5. "The same request takes a filter address from another VF." Fixed with the proposed wording.
6. "A VF handed to another guest..." placement. Fixed: the reset sentence now opens the second paragraph and the
   consequence follows it directly ("So the next guest that gets the VF receives the frames for the filters of the
   guest before it, and the PF still gets none for its own address.").
7. "the same 22 fail again with the series reverted". Fixed: cut from the cover letter. The README keeps the reverted
   arm, marked as the same tree as the base.
8. The 6.18.64 distribution-kernel sentence. Fixed the better way, as proposed: a new run with VF0 passed through to
   a KVM guest through vfio-pci. The host machine is QEMU 8.2.2 with `-device igb`, an emulated VT-d and the test
   kernel; inside it the guests run in QEMU 10.0.13 with KVM and the unpatched kernel. Four arms: base 6/12 checks,
   patch 1 10/12, series 12/12, reverted 6/12 (results/guest-*.txt). The distribution-kernel sentence is gone, and
   the cover letter's test paragraph and table now come from this run. The run in one kernel stays as the second,
   wider run (47 checks, 22 fail on the base, none with the series).
9. Question 1 too long. Fixed with the proposed split.
10. "I left out Cc: stable because this is an RFC." Fixed: cut.
11. Patch 1, vague sentence about revoked VFs. Fixed with the proposed wording; the sentence before it (the PF
    rejects requests from an untrusted VF with a host-set MAC) stays, because the new sentence depends on it.
12. Patch 1, "The clear request and the reset now call one helper." Fixed: cut.
13. Patch 1, long sentence. Fixed: split after "function level reset".
14. Note below `---`. Fixed: four sentences in each patch (pseudonym and DCO, take it over, AI tools wrote the code,
    message and test with the models in the cover letter, the scripts go to the igb maintainers separately). I kept
    "the DCO needs a known identity", because it says why the tag is missing. Patch 2 also points to an I350 log on
    intel-wired-lan (March 2023) that shows the "invalid MAC filter" message right after the VFs came up: real
    hardware evidence for that patch, checked by reading the archived message.
15. REPORT workaround. Fixed after checking the base log. Filters added before the host set the MAC survive trust off
    and a reset (`filter-gone-after-trust-off-and-reset` fails on the base). The test re-creates the VFs (sriov_numvfs 0,
    then 2) at the start of every section. In the section after "vf0 is reset while it holds addresses of the PF", the
    table shows entry 0 with the PF again and no entry left from the old vf0. The workaround now says to set the MAC before the VF is given to a
    guest, and that earlier filters stay until the VFs are created again, which in the test also gave the PF its
    entry back.
16. Lore search for an existing fix. Done as far as possible: lore.kernel.org refuses non-browser clients from these
    hosts, so a direct lore search was not possible (recorded in SUMMARY.md). Patchwork (netdevbpf and
    intel-wired-lan) was searched again at 20:12Z. Two web searches at about 21:50Z (search-engine indexes that include
    lore pages) for the log message and for the entry reuse found only the commits the Fixes tags name (4827cc37796a;
    584af82154f5 with its 2021 stable backports; the 2018 receive-filter series with 872f923c5b38), the trust patch
    1b8b062a99dc, and fixes in other drivers (iavf). No report or fix of the three causes.
17. Patch 2 is functional, not a security fix. Accepted: it stays in the series, and the queue item gives the reason.
    It is a regression since v5.16 (also in the 2021 stable backports), in the same function as patch 1, and the
    patches 1 and 3 arm shows that dropping it leaves the security fixes intact (reset 6/6, owner 11/11).

## Trade-offs and choice

Agreed on all five (three patches, B2, clearing on reset, private scripts, unsigned RFC) and on the choice for both
questions; nothing changed there.

## Also changed in this revision (not from a critic)

- Recipients: `get_maintainer.pl` also lists the authors of the three commits in the Fixes tags (Yury Kylulin, Karen
  Sornek, Vinicius Costa Gomes, role `blamed_fixes`). They are now in Cc of mail 1, as the brief asks for the
  `get_maintainer.pl` recipients; the temporary section says their addresses may bounce.
- The private report asks to keep the discussion of the fixes on the lists, since maintainer-netdev.rst says
  discussion must stay public; the private mail only carries the scripts that security-bugs.rst keeps off the lists.
- The private report now has the guest-test scripts and how they ran.
- Commit messages were rewritten with `git commit-tree` on the same trees (author, committer and dates unchanged).
