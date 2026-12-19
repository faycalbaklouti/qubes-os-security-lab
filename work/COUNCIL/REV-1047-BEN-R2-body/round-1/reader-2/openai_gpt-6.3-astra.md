1. This adds a read-only `virt_mode` property to dom0 and caches the first successful read for the lifetime of qubesd. If the kernel value is unavailable, the property returns an empty string and tries again on the next request.

2. The previous PR revision reopened `/sys/hypervisor/guest_type` on every property read. The effect on users and the original problem on main are not stated.

3. AdminVM reports `pv` or `pvh` from the kernel, refuses writes, and caches successful reads only.

4. The cache follows the existing `start_time` pattern and cuts seven file opens to one. Retrying failed reads avoids caching an unavailable value.

5. I'd check that the tests cover a failed read followed by a successful one, that subsequent reads use the cache, and that the 36 test errors also occur on main. The new audit log link still points to `PROOF_URL`.

6. “On the same boot, block, PCI and USB listings matched the benchmarked commits' output and took about as long ([logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f1b58ab6999c5dc76ea6d018e50a48a06216e18b/proofs/QubesOS__qubes-core-admin__1047-virt-mode/README.md)).”

7. Yes. I'd want to see how the cache and retry behavior were tested, especially since the live PVH boot failed and the suite reports 103 failures and 36 errors.
