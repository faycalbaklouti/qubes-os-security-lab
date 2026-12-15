import sys
p = sys.argv[1] + "/tools/xenstored/domain.c"
s = open(p).read()
old = """	conn_free_buffered_data(conn);

	talloc_free(conn->in);

	domain->interface->req_cons"""
new = """	conn_free_buffered_data(conn);

	talloc_free(conn->in);
	conn->in = NULL;

	domain->interface->req_cons"""
assert s.count(old) == 1
s = s.replace(old, new)
open(p, "w").write(s)
