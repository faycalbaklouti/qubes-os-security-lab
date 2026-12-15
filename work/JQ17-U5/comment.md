The connection limit from 7ca6dd713b5a (`MAX_CONNECTIONS_PER_DOMAIN = 2`) is only on `main`, so `release4.3` (qubes-gui-daemon 4.3.20) still has no per-qube limit. The numpy commit from the same PR was backported as 2e88c4f, but this one wasn't. It cherry-picks cleanly onto `release4.3`.

Written with AI assistance.
