import sys
p = sys.argv[1] + "/tools/xenstored/domain.c"
s = open(p).read()
old = """	/* Avoid triggering watch events when the domain's nodes are deleted. */
	conn_delete_all_watches(domain->conn);

	talloc_free(domain->conn);
"""
new = """	/* Avoid triggering watch events when the domain's nodes are deleted. */
	conn_delete_all_watches(domain->conn);

	/*
	 * A device model connection targeting this domain holds a talloc
	 * reference to its connection. Drop it, as talloc_free() would only
	 * remove that reference and leave the connection alive.
	 */
	list_for_each_entry(c, &connections, list) {
		if (c->target == domain->conn) {
			talloc_unlink(c, c->target);
			c->target = NULL;
		}
	}

	talloc_free(domain->conn);
"""
assert s.count(old) == 1
s = s.replace(old, new)
old2 = """int do_release(const void *ctx, struct connection *conn,
	       struct buffered_data *in)
{
	struct domain *domain;
"""
new2 = old2 + "\tstruct connection *c;\n"
assert s.count(old2) == 1
s = s.replace(old2, new2)
open(p, "w").write(s)
