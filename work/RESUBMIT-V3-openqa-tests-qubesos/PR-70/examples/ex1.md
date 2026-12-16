Seen that "qrexec_timeout" is also increased. The 60s is too short even for systemd timeout, which has DefaultTimeoutStopSec=90s, and we can't get any useful information of why the shutdown hanged.

For: https://github.com/QubesOS/qubes-issues/issues/1512

---

Failed to shutdown disposable template on Debian:

https://openqa.qubes-os.org/tests/162497#step/system_tests/27

The test does:

- start 2 disposable templates
- shuts down 2 disposable templates
