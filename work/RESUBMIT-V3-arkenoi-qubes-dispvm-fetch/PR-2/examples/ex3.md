Initial version of qubes-dispvm-fetch

Fetch a URL or git repository in a disposable qube and copy the result into
dom0 ~/QubesIncoming/dispvm-fetch/. dom0 parses the tar stream itself, accepts
only plain files and directories with clean names within size/count/time
limits, writes them with fixed permissions and ignores archive metadata.
Includes a 21-case hostile-disposable test suite that runs without Qubes.
