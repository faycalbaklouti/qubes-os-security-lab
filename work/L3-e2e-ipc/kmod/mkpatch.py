import os
os.chdir("/srv/qubes-lab/runs/completion-20261212/L3-e2e-ipc/kmod")
c = open("evtchn.c.orig").read()
add = '''	case IOCTL_EVTCHN_STATUS: {
		struct ioctl_evtchn_status ist;
		struct evtchn_status status = {};

		rc = -EFAULT;
		if (copy_from_user(&ist, uarg, sizeof(ist)))
			break;

		rc = -EINVAL;
		if (ist.dom != DOMID_SELF && ist.dom >= DOMID_FIRST_RESERVED)
			break;

		rc = -EACCES;
		if (u->restrict_domid != UNRESTRICTED_DOMID &&
		    ist.dom != DOMID_SELF && ist.dom != u->restrict_domid)
			break;

		status.dom = ist.dom;
		status.port = ist.port;
		rc = HYPERVISOR_event_channel_op(EVTCHNOP_status, &status);
		if (rc)
			break;

		ist.status = status.status;
		rc = -EFAULT;
		if (copy_to_user(uarg, &ist, sizeof(ist)))
			break;

		rc = 0;
		break;
	}

	default:
		rc = -ENOSYS;
'''
old = '''	default:
		rc = -ENOSYS;
'''
assert c.count(old) == 1
open("evtchn.c", "w").write(c.replace(old, add))
h = open("evtchn.h.orig").read()
end = "#endif /* __LINUX_PUBLIC_EVTCHN_H__ */"
addh = '''/*
 * Query the status of event channel @port in domain @dom (or DOMID_SELF)
 * with EVTCHNOP_status. On success, @status is one of the EVTCHNSTAT_*
 * values from xen/interface/event_channel.h. Xen returns -ESRCH if the
 * domain does not exist. A restricted file descriptor may only query
 * DOMID_SELF and the domain it is restricted to.
 */
#define IOCTL_EVTCHN_STATUS				\\
	_IOC(_IOC_READ|_IOC_WRITE, 'E', 8, sizeof(struct ioctl_evtchn_status))
struct ioctl_evtchn_status {
	unsigned int dom;
	unsigned int port;
	unsigned int status;
};

''' + end
assert h.count(end) == 1
open("evtchn.h", "w").write(h.replace(end, addh))
