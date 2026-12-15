# Evidence gathered for the #257 decision (15 Dec 2026)

## Callers of qrexec-client-vm --buffer-size

Search: `grep -rIn --exclude-dir=.git -e '--buffer-size' /srv/qubes-lab/repos` over 205 audited QubesOS and community repositories (clones refreshed every 6 h), excluding qubes-core-qrexec itself:

    ./qubes-core-agent-linux/debian/changelog:2471:  * qrexec: add qrexec-client-vm --buffer-size option

No program in those repositories passes the option. The only user is our own open PR QubesOS/qubes-core-agent-linux#703 (Add qubes.ConnectUDP and qvm-connect-udp [feat:mid], not merged).

## How #703 uses it (from its diff)

    /// qrexec's largest rings, for throughput. A call with them shares 513 pages
    /// through gntalloc (two rings of 256 and a control page); a call with the
    /// default rings shares 33.
    const LARGE_RINGS: &str = "--buffer-size=1048576";
    /// The limit on the pages that the programs of a qube share through gntalloc.
    /// At the kernel's default of 1,024, a second call with the largest rings
    /// would fail to start, so a call uses them only if the limit has been raised
    /// far above that, as the Qubes GUI agent does (to 2^30).
    const GNTALLOC_LIMIT: &str = "/sys/module/xen_gntalloc/parameters/limit";
    const LARGE_RINGS_FROM: u64 = 16384;

and its test: ring_option(Some("1024\n")) == None, ring_option(Some("16384\n")) == Some("--buffer-size=1048576").

## QubesOS/qubes-issues#11059 (alex-schose, open, P: default)

Title: "qrexec calls from a single qube fail above ~10-25 concurrent: xenstored per-domain transaction quota exhausted during data-vchan setup, reported only as 'Data vchan connection failed'". The calls in its reproducer use the default buffer size (`qrexec-client-vm dom0 admin.vm.List`). PR #257 retries only when the requested size is larger than VCHAN_BUFFER_SIZE, so it does not change that case.
