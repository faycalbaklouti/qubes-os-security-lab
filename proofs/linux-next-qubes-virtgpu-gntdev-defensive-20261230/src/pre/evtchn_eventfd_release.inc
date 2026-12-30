static void evtchn_eventfd_release(struct per_user_data *u)
{
	struct evtchn_eventfd *keventfd, *tmp;
	unsigned long irqflags;
	bool found = false;

	spin_lock_irqsave(&evtchn_eventfds_lock, irqflags);

	list_for_each_entry_safe(keventfd, tmp, &evtchn_eventfds_list, list) {
		if (keventfd->user == u) {
			evtchn_eventfd_deactivate(keventfd);
			found = true;
		}
	}

	spin_unlock_irqrestore(&evtchn_eventfds_lock, irqflags);

	if (found)
		flush_workqueue(evtchn_eventfd_cleanup_wq);
}
