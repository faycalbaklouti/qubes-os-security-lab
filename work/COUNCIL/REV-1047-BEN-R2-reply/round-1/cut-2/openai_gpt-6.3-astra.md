REPLACE "now keeps its first successful read of" WITH "now caches the first successful read of" because caching is the term Ben used.
DELETE "the way" because the comparison with `start_time` is unnecessary.
DELETE "start_time keeps its /proc/uptime value (his own fd67d2f6)." because Ben asked about caching `virt_mode`, not the earlier implementation.
REPLACE "qubesd has one such object, so the file is read once" WITH "The file is read once" because the process lifetime already states the cache scope.
REPLACE "That still follows a change of mode: dom0's mode can change only with a reboot, which restarts qubesd." WITH "Dom0's mode can change only on reboot, which restarts qubesd." because the reboot explains why the cache stays current.
REPLACE "A failed read isn't kept; it still returns an empty string, and the next access tries again." WITH "Failed reads return an empty string and are retried on the next access." because retrying already implies failures aren't cached.
