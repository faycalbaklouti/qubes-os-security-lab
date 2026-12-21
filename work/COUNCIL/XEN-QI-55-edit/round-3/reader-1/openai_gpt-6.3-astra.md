1. A compromised qube providing a block device can obtain unrelated memory from a Windows qube using that device. The Windows disk driver accepts a sector size change without telling Windows, so it can transfer more memory than Windows requested.

2. Windows qubes using xenvbd with disks attached from another qube are affected. A successful 4 KiB write landed at the wrong offset and exposed seven extra pages, including one from another process. This was demonstrated with Qubes Windows Tools 4.3.0-1 in `current-testing`, not the version in `current`.

3. Not stated in full. The upstream report proposes a three-part fix, but only the first part is described. A test build stopped the observed leak.

4. Not stated. I understand why the driver and Windows must agree on sector size, but not why the proposed fix needs three parts or what makes the first part weaker.

5. Does the version in `current` also leak memory? Which parts of the proposed fix were in the tested build? Does that build also restore correct read and write offsets and handle disk reconnection correctly?

6. I would have skimmed these sentences:

   > The R4.4 development branch pins `db1af4dede92` too.

   > 4.3.0-1 could still include a fixed driver before it reaches `current`.

   > On 21 Dec, xenvbd master was still at `df4cd2c55715` (11 Nov).

   > I found no public reply by 21 Dec.

   > Written with AI assistance: AI models found, tested and described the bug with no step done by hand, and Claude Opus 5.5 wrote the update, reviewed by GPT 6.3 Astra.

7. There is no “Testing and verification” section. I’d open the driver log excerpt to check the original observation, then follow the proof link for the fixed-build results. The visible scan already makes the memory disclosure clear.
