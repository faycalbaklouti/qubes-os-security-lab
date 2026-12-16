1. A qube can write to a block device its backend offers read-only when the device is required at startup. The fix makes the startup path honor the backend’s read-only mode, even if the assignment requests write access.

2. Users who assign a read-only block device with `qvm-block assign --required` without `read-only=yes` can have the receiving qube modify the backing file.

3. For required block devices in mode `r`, `xen.xml` sets `read-only=yes` on a copy of the assignment options before rendering the libvirt configuration.

4. Startup bypasses the check used by dynamic attach. Putting the check in `xen.xml` avoids changing detach behavior. Overriding `read-only=no` lets the qube start rather than introducing a new startup failure.

5. I’d check that writable devices still honor the assignment, that the saved assignment stays unchanged, and that both omitted and explicit `read-only=no` options are covered. I’d also ask whether the fix will be backported to `release4.3`.

6. “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I’d want to see that the same write modified the backing file before the fix and failed afterward, and that a writable device still worked.
