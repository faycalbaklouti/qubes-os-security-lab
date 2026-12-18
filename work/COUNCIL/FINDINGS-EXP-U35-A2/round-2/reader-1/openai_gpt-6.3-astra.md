1. The audit found a memory corruption issue in virglrenderer while reviewing the VirtIO-GPU stack planned for Qubes OS. It also documents five other bugs and two fixes missing from the latest virglrenderer release. No current Qubes OS installation is affected by the planned stack, according to the audit.

2. A malicious guest can corrupt memory in the host VMM process under an uncommon, optional AMD GPU configuration. The audit demonstrated the memory corruption in a harness, but didn't run QEMU or use a real GPU. The other findings concern crashes, hangs, memory growth and a mapping lifetime bug in the proposed device server.

3. The change adds an advisory, audit notes and supporting evidence. It documents exposure checks, a workaround, the proposed upstream fix and the results of testing prototype fixes for the other findings. It doesn't change the software that users run.

4. The advisory separates the upstream security issue from bugs in software Qubes OS doesn't ship. The proposed fix follows the size checks already used by two other renderers. The remaining findings stay in the tracker because they're either already fixed upstream or weren't reported by users.

5. I'd check three things before merging:

   - Does the evidence support the unconditional claim that no Qubes OS repository ships the server? The December 18 check excluded the development repositories.
   - Does the advisory distinguish clearly enough between the demonstrated harness results and the conclusions drawn from reading QEMU's source?
   - In the audit notes, does “Upstream fixed both bugs on main in June and July 2026” refer to finding 6? It immediately follows the discussion of findings 3 and 4, which the same page says remain unfixed.

6. I skimmed or would have skipped these sentences:

   > virglrenderer publishes no security contact, and its comparable fixes of 2026 went in as public merge requests.

   > The developer of the server should get it at that point.

   > The verification pass spot-checked these against fresh clones.

   > The review read every entry that dismissed a memory-safety candidate.

   > The audit notes cover the other findings.

   > The audit notes cover the findings.

   > The logs are unchanged apart from these replacements: host names became "lab host", working folders of the audit became `<work>`, and the names of the audit and of its verification pass became "audit" and "verifier".

   > Written with AI assistance.

   I also skimmed the repeated model attribution lists, file inventories and descriptions of renamed logs. They make sense as provenance records but don't help me judge the findings on a first reading.

7. There is no collapsed “Testing and verification” section in the supplied text. I'd open one if it summarized which results came from real hardware, which came from mocked libraries and which came from source inspection. That distinction matters most to my assessment of the security claim.
