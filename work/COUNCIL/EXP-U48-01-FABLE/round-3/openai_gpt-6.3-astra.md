BLOCKING: none

NON-BLOCKING:
- The smallest fix is to require a valid LVFS PKCS#7 signature over the exact metadata before moving it into the trusted directory. The production diff does only that. | Keep both verification steps.
- `contrib/qubes/src/fwupd_receive_updates.py:181-263` owns the trust decision. Lines 193-203, 205-215 and 216-226 construct parallel copy commands; lines 229-249 run and check them. Lines 251-255 and 258-260 enforce distinct checks. | Keep the three transfers. Removing the repeated command prefix would require rewriting existing code.
- I searched `contrib/qubes` for `qvm-run`, `FWUPD_PKI`, `.p7b`, `openssl`, verification helpers and signing fixtures. `src/vms/fwupd_download_updates.py:75-98` already exports the signatures. `src/qubes_fwupd_update.py:24-47` filters terminal output, so it cannot replace the binary copy. `data/pki/meson.build:6-10` installs the metadata CA. | Keep the existing export and the separate metadata CA path.
- `contrib/qubes/src/fwupd_receive_updates.py:243` explicitly waits for a process whose context manager already waits on exit. ([docs.python.org](https://docs.python.org/3/library/subprocess.html)) | The line is redundant, but matches the two existing waits. No blocking deletion.
- `contrib/qubes/test/test_qubes_fwupdmgr.py:218-248` reuses `TestQubesFwupdmgr.setUp()` and checks what reaches the trusted directory. The missing-signature case exercises the copy failure, while the other rejection cases exercise OpenSSL. None tests only a guard. | Keep all four cases. The mocked jcat check limits these tests to receiver behavior.
- `contrib/fwupd.spec.in:230` adds the OpenSSL dependency. Metadata without a valid classic LVFS signature is now refused even with `ignore_postquantum` enabled. No existing operator, option default or test changes. | Keep the dependency and unconditional signature requirement.
- Reviewed tree `86a283b09908f7bc378507ed5e8f15f6cacb5c84`. All three changed file hashes match the supplied patches. | Static shape review only; test results were reported in `RESPONSES.md`, not independently rerun.

CHOICE: n/a

VERDICT: ship
