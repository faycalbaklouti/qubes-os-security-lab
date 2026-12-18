# Council FINDINGS-EXP-U35-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 50 cuts applied, 0 not found | - | - | 87 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 51 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U35-A2/round-2/cut-docs-prose.patch` (50 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The guest controls both sizes that matter: the size of a GEM buffer and, separately, the size of the blob it creates for that buffer." WITH "The guest independently sets the sizes of the GEM buffer and its blob."
- REPLACE "virglrenderer runs inside the VMM process, so the guest crosses the boundary between the VM and the host process that runs it." WITH "virglrenderer runs in the host VMM process, so the guest crosses the VM boundary."
- REPLACE "Of the packages checked on 18 December 2026, from Arch Linux, Fedora 45, Debian sid and Debian 13, only the Arch Linux package has the amdgpu renderer." WITH "Of the four packages checked on 18 December 2026 (Arch Linux, Fedora 45, Debian sid and Debian 13), only Arch's has the amdgpu renderer."
- REPLACE "The effect is memory corruption in the VMM process, the precondition is opt-in and uncommon, and the evidence is a harness without a GPU." WITH "The VMM memory corruption requires an uncommon opt-in configuration and was shown in a harness without a GPU."
- REPLACE "The amdgpu renderer checks the size of the shared-memory blob ([3f8af0ac][3f8af0ac]) but not the size of a blob that is backed by a GEM buffer." WITH "The amdgpu renderer checks the size of the shared-memory blob ([3f8af0ac][3f8af0ac]) but not of a GEM-backed blob."
- REPLACE "You are affected only when all three checks find their condition and your virglrenderer doesn't have the fix." WITH "You are affected only if all three conditions hold and your virglrenderer lacks the fix."
- REPLACE "A check that finds nothing doesn't always rule its condition out." WITH "A negative result can miss a condition."
- REPLACE "A number above 0 means that a running process has the option on its command line, so check that it is on." WITH "A positive count means a running process names the option. Check that it's enabled."
- REPLACE "A virglrenderer build without the amdgpu renderer, such as the Fedora and Debian packages, also doesn't have the code." WITH "Alternatively, use a build without the amdgpu renderer, such as Fedora's or Debian's."
- REPLACE "With a virglrenderer without the amdgpu renderer, check 2 prints a count of 0." WITH "Without the amdgpu renderer, check 2 prints 0."
- REPLACE "Patched is main with the fix." WITH "`patched` means main plus the fix."
- DELETE "The other findings stay in this tracker."
- REPLACE "The audit read the server's six Rust sources and the frontend in full." WITH "The audit covered all six Rust source files and the entire frontend."
- REPLACE "The server doesn't trust the guest: every byte in the virtqueues, every cross-domain command and every DRM command is guest data." WITH "The server treats all virtqueue data, cross-domain commands and DRM commands as untrusted guest input."
- REPLACE "A separate verification pass rebuilt everything from fresh clones and ran each finding again with its own programs." WITH "Independent verification rebuilt everything from fresh clones and retested each finding with separate programs."
- DELETE "Finding 6 reports nothing new."
- REPLACE "The first pass showed the unmap. The verification pass added the second effect, a buffer mapped past its slot at a fixed address." WITH "The first pass showed the unmap. Verification also showed a buffer mapped past its fixed-address slot."
- REPLACE "The review found that nobody had checked them, so only QEMU is named." WITH "Only QEMU was checked, so only QEMU is named."
- REPLACE "The first reports gave figures for it. They come from a host with KSM on, which skews memory accounting, so the pages state the growth without a figure." WITH "The original figures came from a host with KSM on. KSM skews memory accounting, so the pages report growth without figures."
- DELETE ", the deepest part of this surface"
- REPLACE "The published frontend and server together, which can't run together yet." WITH "The published frontend and server, which can't yet run together."
- REPLACE "The open pull requests that wire the device into Qubes OS were listed, but not reviewed." WITH "The audit listed but didn't review the open pull requests for Qubes OS integration."
- REPLACE "Every artifact was replayed and assigned to a cause." WITH "Every artifact was replayed and classified by cause."
- REPLACE "The executions are libFuzzer's count at its last status line, summed over the jobs in fork mode." WITH "Execution counts sum libFuzzer's last reported count across fork-mode jobs."
- REPLACE "It is the debug name of a GPU context, which the seeds set." WITH "The seeds set it as a GPU context's debug name."
- DELETE ", the deepest part of this surface"
- REPLACE "No checked Qubes OS package repository had a package of the VirtIO-GPU device server or of the code behind it, on 14 December 2026 or on 18 December." WITH "On 14 and 18 December 2026, none of the Qubes OS repositories checked packaged the VirtIO-GPU device server or its supporting code."
- REPLACE "That comes from a search for the feature names, not from a run." WITH "This was a source search for feature names, not a live test."
- REPLACE "In the Xen build of the VirtIO-GPU device server, the server unmaps a guest's ring page before rutabaga writes its reply into that page." WITH "The Xen build of the VirtIO-GPU device server unmaps a guest's ring page before rutabaga writes its reply there."
- REPLACE "Without the `xen` feature the code is fine, because the guest's memory stays mapped while the server runs." WITH "Without `xen`, guest memory stays mapped while the server runs."
- DELETE "The code is unreleased."
- REPLACE "The two qubes are PVH qubes from `fedora-44-xfce`." WITH "Both PVH qubes use `fedora-44-xfce`."
- REPLACE "The full script was recovered from the verification session record." WITH "The verification session record supplied the full script."
- DELETE "A command with a size of 0 makes the server loop forever, and one kind of that command also makes its memory grow without limit. A ring blob with no memory makes the server panic. Starting a context with a Wayland channel and then again without one makes destroying the context hang."
- REPLACE "It is a denial of service only. It is `bug:mid` because it needs only the default capset, and the memory belongs to the domain that runs the server." WITH "This denial of service is `bug:mid` because the default capset suffices and the server's domain owns the memory."
- DELETE "Only source inspection showed this."
- REPLACE "The logs record the resident memory of the process before and after each run. They come from a build host with KSM on, so this page gives no figure for the growth." WITH "The logs record resident memory before and after each run. The build host had KSM on, so this page omits growth figures."
- REPLACE "All runs are harness runs on a build host without Xen or a GPU, on 14 December 2026, with KSM on." WITH "All harness runs used a build host without Xen or a GPU on 14 December 2026, with KSM on."
- REPLACE "Both were shown in a harness, and both are fixed on main." WITH "A harness showed both bugs. Main fixes both."
- REPLACE "A larger index overflows a heap buffer in `amdgpu_renderer_submit_fence()`, which ASan reports as a heap-buffer-overflow." WITH "ASan reports a heap overflow in `amdgpu_renderer_submit_fence()` for a larger index."
- REPLACE "Build against a virglrenderer commit that has these fixes, or a release that has them once there is one." WITH "Build against a virglrenderer commit containing both fixes, or a release once it includes them."
- REPLACE "The records of the bug and of its fix are in the [blob-size proof folder](../virgl__virglrenderer__amdgpu-gem-blob-size/README.md)." WITH "The [blob-size proof folder](../virgl__virglrenderer__amdgpu-gem-blob-size/README.md) documents the bug and fix."
- DELETE "No host with an AMD GPU was available."
- REPLACE "The count can't tell whether the fix was applied, because the fix keeps the message." WITH "The fix keeps the message, so the count can't detect it."
- REPLACE "It counts the option name, so check that the option is on." WITH "It counts the name alone. Check that the option is on."
- REPLACE "All runs were harness runs, on 14 December 2026 on a build host without a GPU, with KSM on." WITH "All harness runs used a build host without a GPU on 14 December 2026, with KSM on."
- REPLACE "The library was built from the real sources with ASan and UBSan." WITH "The library was built with ASan and UBSan."
- REPLACE "The fuzzer also found a second NULL dereference:" WITH "The fuzzer found another NULL dereference:"
- DELETE "`poc/poc_blob_size_unmap.c` is the audit's first standalone program for that finding."
- REPLACE "the reverted arms of the audit, with other findings of the same audit." WITH "the reverted runs, including other findings from this audit."

### Reader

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
