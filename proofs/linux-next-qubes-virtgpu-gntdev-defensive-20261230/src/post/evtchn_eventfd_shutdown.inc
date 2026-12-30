static void evtchn_eventfd_shutdown(struct work_struct *work)
{
	struct evtchn_eventfd *keventfd =
		container_of(work, struct evtchn_eventfd, shutdown);
	u64 cnt;

	/* Make sure the eventfd has been initialized in the assign path. */
	synchronize_srcu(&evtchn_eventfds_srcu);

	/*
	 * Once the wait queue entry is gone no new wakeup can queue
	 * notification work; cancel whatever is already pending before
	 * freeing.
	 */
	eventfd_ctx_remove_wait_queue(keventfd->eventfd, &keventfd->wait, &cnt);
	cancel_work_sync(&keventfd->notify);
	eventfd_ctx_put(keventfd->eventfd);
	evtchn_put(keventfd->port);
	kfree(keventfd);
}
