qvm-run has quite significant overhead, both in terms of memory and
startup time. And older versions of qvm-run do extra copy of stdin. Try
using qrexec-client-vm if it's available.

QubesOS/qubes-issues#10855
