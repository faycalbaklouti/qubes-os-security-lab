QubesOS/qubes-app-linux-pdf-converter#68, opened 2026-12-14T08:30:09Z by guptapratykshh (not us), open.
Title: packaging: require qpdf for PDF password support

Fixes QubesOS/qubes-issues#11397

Install qpdf as a runtime dependency of the VM package on Fedora, Debian, and Arch Linux. When password protection is requested, the converter calls qpdf to re-encrypt the sanitized output. Declaring it as a required dependency makes that path available even on minimal installations.
