#!/usr/bin/env python3
import os, subprocess, sys
WT = sys.argv[1]
ENV = dict(os.environ, GIT_AUTHOR_NAME="faycalbaklouti", GIT_AUTHOR_EMAIL="uugzozefng@proton.me",
           GIT_COMMITTER_NAME="faycalbaklouti", GIT_COMMITTER_EMAIL="uugzozefng@proton.me",
           GIT_AUTHOR_DATE="2026-12-12T09:00:00+0000", GIT_COMMITTER_DATE="2026-12-12T09:00:00+0000")
def rep(path, old, new):
    p = os.path.join(WT, path); t = open(p).read()
    assert t.count(old) == 1, (path, old[:80], t.count(old))
    open(p, "w").write(t.replace(old, new, 1))
def commit(msg):
    subprocess.run(["git", "-C", WT, "commit", "-qa", "-F", "-"], input=msg, text=True, env=ENV, check=True)
F = "drivers/block/xen-blkback/xenbus.c"
rep(F, """		ring->st_print = jiffies;
		ring->active = true;
	}
""", """		ring->st_print = jiffies;
	}
""")
rep(F, """		goto fail;
	}

	return 0;

fail:
	list_for_each_entry_safe(req, n, &ring->pending_free, free_list) {""", """		goto fail;
	}

	ring->active = true;
	return 0;

fail:
	list_for_each_entry_safe(req, n, &ring->pending_free, free_list) {""")
commit("""xen-blkback: mark a ring active only after it was set up

xen_blkif_alloc_rings() marks every ring active before
read_per_ring_refs() has filled its pending_free list. If the frontend
leaves out event-channel or a ring-ref, or gives values that cannot be
mapped, read_per_ring_refs() fails with pending_free empty, and
frontend_changed() calls xen_blkif_disconnect(). That function counts
the pending_free entries of every active ring and hits
WARN_ON(i != XEN_BLKIF_REQS_PER_PAGE * blkif->nr_ring_pages), so any
frontend can put a warning into the backend's log at will, or crash a
backend that runs with panic_on_warn.

Set ring->active once read_per_ring_refs() has succeeded. A ring that
failed has already freed its requests and unmapped its ring, so
xen_blkif_disconnect() has nothing to do for it.

Fixes: 464644113077 ("xen/blkback: fix disconnect while I/Os in flight")
""")
rep(F, """	while (--i >= 0) {
		ring = &blkif->rings[i];
		kthread_stop(ring->xenblkd);
	}""", """	while (--i >= 0) {
		ring = &blkif->rings[i];
		kthread_stop(ring->xenblkd);
		ring->xenblkd = NULL;
	}""")
commit("""xen-blkback: clear xenblkd after stopping it on a start error

If kthread_run() fails for one ring in xen_update_blkif_status(), the
threads already started for the earlier rings are stopped with
kthread_stop(), but ring->xenblkd keeps pointing to them.
xen_blkif_schedule() clears the pointer only when it gets to run; a
thread that is stopped before that leaves a stale pointer, and the next
xen_blkif_disconnect() calls kthread_stop() on a task_struct that may
already be freed.

Clear ring->xenblkd after stopping the thread.

Fixes: 2fb1ef4f1226 ("xen/blkback: pseudo support for multi hardware queues/rings")
""")
