struct evtchn_eventfd {
	struct eventfd_ctx *eventfd;
	evtchn_port_t port;
	/* Owning file, for per-file lookup and teardown. */
	struct per_user_data *user;
	struct work_struct shutdown;
	struct work_struct notify;
	wait_queue_entry_t wait;
	struct list_head list;
	poll_table pt;
};
