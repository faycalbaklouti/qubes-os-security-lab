static bool evtchn_eventfd_is_active(struct evtchn_eventfd *keventfd)
{
	lockdep_assert_held(&evtchn_eventfds_lock);

	return !list_empty(&keventfd->list);
}
