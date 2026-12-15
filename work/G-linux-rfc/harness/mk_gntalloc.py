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
F = "drivers/xen/gntalloc.c"
rep(F, """		list_add_tail(&gref->next_gref, &queue_gref);
		list_add_tail(&gref->next_file, &queue_file);
		gref->users = 1;
		gref->file_index = op->index + i * PAGE_SIZE;
		gref->page = alloc_page(GFP_KERNEL|__GFP_ZERO);
		if (!gref->page) {
			rc = -ENOMEM;
			goto undo;
		}
""", """		gref->users = 1;
		gref->file_index = op->index + i * PAGE_SIZE;
		gref->page = alloc_page(GFP_KERNEL|__GFP_ZERO);
		if (!gref->page) {
			kfree(gref);
			rc = -ENOMEM;
			goto undo;
		}
""")
rep(F, """						 readonly);
		if (rc < 0)
			goto undo;
		gref_ids[i] = gref->gref_id = rc;
	}
""", """						 readonly);
		if (rc < 0) {
			__free_page(gref->page);
			kfree(gref);
			goto undo;
		}
		gref_ids[i] = gref->gref_id = rc;
		list_add_tail(&gref->next_gref, &queue_gref);
		list_add_tail(&gref->next_file, &queue_file);
	}
""")
subprocess.run(["git", "-C", WT, "commit", "-qa", "-F", "-"], text=True, env=ENV, check=True, input="""\
xen/gntalloc: fix page leak and gref_size underflow in add_grefs()

add_grefs() puts each new gref on the queue lists before it allocates
the page and grants access to it. If alloc_page() or
gnttab_grant_foreign_access() fails for gref i, the undo path subtracts
op->count - i from gref_size and then calls __del_gref(), which
decrements gref_size once more for each of the i + 1 queued grefs. That
is one more than gntalloc_ioctl_alloc() added, so gref_size wraps
around and every later GNTALLOC_IOCTL_ALLOC_GREF on the system fails
with -ENOSPC. If the grant failed, gref->gref_id is still 0, so
__del_gref() does not free the page and it leaks.

Queue a gref only after its page is granted, and free the page and the
gref directly when one of the two steps fails.

Fixes: dd3140588d95 ("xen-gntalloc: Userspace grant allocation driver")
""")
