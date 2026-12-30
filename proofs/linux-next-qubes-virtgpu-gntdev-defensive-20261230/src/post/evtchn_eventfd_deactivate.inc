static void evtchn_eventfd_deactivate(struct evtchn_eventfd *keventfd)
{
	lockdep_assert_held(&evtchn_eventfds_lock);

	if (!evtchn_eventfd_is_active(keventfd))
		return;

	list_del_init(&keventfd->list);
	queue_work(evtchn_eventfd_cleanup_wq, &keventfd->shutdown);
}
