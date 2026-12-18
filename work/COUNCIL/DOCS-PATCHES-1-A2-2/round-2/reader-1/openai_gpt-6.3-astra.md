1. This rewrites eight evidence pages for the first round of Qubes OS hardening patches. It explains which patches survived review, which were replaced or withdrawn, and what the original tests actually established.

2. Readers could mistake successful tests of an earlier patch for evidence that the current patch works. That matters particularly for the GUI daemon and core agent, whose original patches introduced clipboard and networking regressions.

3. It puts patch status near the top of each page, links to later reviews and upstream fixes, distinguishes lab tests from live Qubes tests, and folds longer test output. It also replaces many local report paths with repository links.

4. Readers need to know whether the results apply to the patch they can download before spending time examining individual tests. Keeping the original results preserves the evidence behind the earlier decisions.

5. I'd check four things before merging:
   - Does the November 30 `git am` log support the claim that patches still apply to **current** upstream on December 18?
   - Why does GUI agent finding 9h list seven regression cases but report eight passing tests?
   - Does the first QubesDB patch link point to the withdrawn version or its replacement?
   - Does the virtualization page describe the right kernel patch? Its status discusses netback and privcmd, but its test section covers pciback and the kernel updater.

6. I skimmed or would have skipped these sentences, particularly where they repeat across pages:

   - “All working trees were clean after the commit.”
   - “That repository was not modified.”
   - “The patch has 71271 bytes and was made with `git format-patch -1`.”
   - “The secret regex scan found no matches.”
   - “The patch was made with `git format-patch main..HEAD`: 63362 bytes, 13 files, +1177/-82.”
   - “The patch has 36894 bytes and the SHA-256 `89d6cc5ed95cbf80e4ef301ccf195fe64e56defea01f0c052319f361268c3516`.”
   - “QubesDB shares configuration between dom0 and each qube.”
   - “`qubes-linux-utils` contains the partition table tool and file copy code.”
   - “All work ran on the lab host.”
   - “The hunk headers and the diffstat are updated (+3 lines).”
   - “The context line of 0011 changes from `}` to `g_clear_pointer(&tmp, g_free);`, and its header from `-20291` to `-20294`.”
   - “Neither repository has C sources, so no gcc or ASan build applies.”
   - “After the fix: PASS.” (Repeated across findings.)
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no fold titled “Testing and verification.” I'd open the individual test folds where the results need explaining, especially the GUI agent test counts, and follow the second-pass evidence links before relying on any results for a replacement patch.
