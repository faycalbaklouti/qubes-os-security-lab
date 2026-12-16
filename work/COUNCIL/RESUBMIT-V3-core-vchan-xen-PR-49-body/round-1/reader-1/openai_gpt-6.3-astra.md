1. This prepares libvchan for restricting privcmd in ordinary qubes without breaking qrexec startup. It moves peer checks to the event channel device where possible, but the required Linux ioctl is still an RFC.

2. In a qube with restricted privcmd, qrexec fails to start and `qvm-start` times out after 150 seconds. Current Qubes installations are unaffected.

3. Ordinary qubes use `IOCTL_EVTCHN_STATUS` when available and otherwise defer opening libxenctrl until the first peer check. dom0 and stubdomains retain their existing checks. With current headers and restricted privcmd, `libvchan_is_open()` relies on ring flags alone.

4. libvchan needs libxenctrl only to check the peer in ordinary qubes. Deferring that dependency lets connections start under restricted privcmd, and the proposed ioctl would allow peer checks without unrestricted access.

5. Why does failure to open libxenctrl fail the peer check, while restricted privcmd can leave a caller waiting indefinitely? I'd want to understand the distinction between those paths and whether we should merge before Linux supports the ioctl. I'd also check peer destruction with both old and new kernels.

6. “I sent it to xen-devel as an RFC on 11 Dec and have had no reply.”

   “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds and tests on a Qubes OS 4.3.2 test host, with no step checked by hand.”

7. Yes. I'd want to see which combinations of headers, running kernel and privcmd restrictions were tested, particularly whether the peer destruction case was exercised without the proposed ioctl.
