1. A compromised qube providing a disk to a Windows qube can receive Windows memory unrelated to the disk write. The report demonstrates this with the shipped Windows driver and explains why Xen treats it as a normal bug despite the security implications for Qubes.

2. Windows users who attach block devices from another qube risk disclosing memory from other processes to that qube. Writes can also succeed at the wrong disk offset, and reads can return data from the wrong location.

3. The report mentions a three-part fix and says a test build prevented the leak. What the complete fix does is not stated.

4. Not stated. The reason for reporting it upstream as a normal bug is clear, but the rationale for the proposed fix is missing.

5. I'd ask what the three parts of the fix are, which version was tested, and whether the corrected driver preserves normal disk reads, writes and reconnections.

6. I skimmed these sentences:

   > Qubes OS builds the shipped driver from xenvbd commit `db1af4dede92`, which `qubes-vmm-xen-windows-pvdrivers` pins.

   > Written with AI assistance: AI models found and verified the bug, ran the tests and wrote this text, with no step done by hand.

7. There is no “Testing and verification” section. I wouldn't open “Shipped driver: log excerpt” on the first read because the visible output already shows the disclosure. I'd open the proof folder to check the reported result with the test build.
