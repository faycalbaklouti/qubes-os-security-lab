/* Builds the real core.c and exports some of its static functions. */
#include "core.c"
void test_handle_input(struct connection *conn) { handle_input(conn); }
void test_handle_output(struct connection *conn) { handle_output(conn); }

/* Same loop as main() runs for delayed requests. */
void test_run_delayed(void)
{
	struct connection *conn;

	list_for_each_entry(conn, &connections, list) {
		struct delayed_request *req, *tmp;

		list_for_each_entry_safe(req, tmp, &conn->delayed, list)
			call_delayed(req);
	}
}
