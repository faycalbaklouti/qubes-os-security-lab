#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

enum xen_irq_type { IRQT_UNBOUND = 0, IRQT_VIRQ, IRQT_EVTCHN };

struct irq_info {
	int refcnt;
	enum xen_irq_type type;
	unsigned int irq;
	uint32_t evtchn;
	bool is_static;
};

struct irq_desc {
	struct irq_info *chip_data;
	int handlers;
	bool shared_allowed;
};

static struct irq_desc *descs[64];
static int evtchn_to_irq[64];

static struct irq_info *evtchn_to_info(uint32_t port) {
	int irq = evtchn_to_irq[port];
	if (irq < 0 || !descs[irq]) return NULL;
	return descs[irq]->chip_data;
}

static void unbind_from_irq(unsigned int irq) {
	struct irq_desc *d = descs[irq];
	struct irq_info *info = d ? d->chip_data : NULL;
	if (!info) return;
	if (info->refcnt > 0) {
		info->refcnt--;
		if (info->refcnt != 0)
			return;
	}
	evtchn_to_irq[info->evtchn] = -1;
	d->chip_data = NULL;
	free(info);
	free(d);
	descs[irq] = NULL;
}

static int bind_evtchn_to_irq_chip(uint32_t port, bool shared) {
	struct irq_info *info = evtchn_to_info(port);
	if (!info) {
		unsigned int irq = port; /* 1:1 mock */
		descs[irq] = calloc(1, sizeof(struct irq_desc));
		info = calloc(1, sizeof(struct irq_info));
		info->refcnt = -1;
		info->type = IRQT_EVTCHN;
		info->irq = irq;
		info->evtchn = port;
		descs[irq]->chip_data = info;
		evtchn_to_irq[port] = (int)irq;
	} else {
#if PATCHED
		if (info->type != IRQT_EVTCHN || !shared || info->refcnt < 0)
			return -16; /* -EBUSY */
		info->refcnt++;
#else
		if (info->type == IRQT_EVTCHN && shared && info->refcnt >= 0)
			info->refcnt++;
		/* BUG: falls through and returns live kernel info->irq! */
#endif
	}
	return (int)info->irq;
}

static int request_irq_mock(unsigned int irq, bool shared) {
	struct irq_desc *d = descs[irq];
	if (d->handlers > 0 && (!d->shared_allowed || !shared))
		return -16; /* -EBUSY */
	if (d->handlers == 0)
		d->shared_allowed = shared;
	d->handlers++;
	return 0;
}

static int bind_evtchn_to_irqhandler_chip(uint32_t port, bool shared) {
	int irq = bind_evtchn_to_irq_chip(port, shared);
	if (irq < 0)
		return irq;
	int ret = request_irq_mock((unsigned int)irq, shared);
	if (ret != 0) {
		unbind_from_irq((unsigned int)irq);
		return ret;
	}
	return irq;
}

static int evtchn_make_refcounted(uint32_t port, bool is_static) {
	struct irq_info *info = evtchn_to_info(port);
	if (!info) return -2;
#if PATCHED
	if (info->refcnt == -1) {
		info->refcnt = 1;
		info->is_static = is_static;
	} else if (is_static) {
		info->is_static = true;
	}
#else
	info->refcnt = 1; /* BUG: clobbers refcnt 2 -> 1! */
	info->is_static = is_static;
#endif
	return 0;
}

int main(void) {
	for (int i = 0; i < 64; i++) evtchn_to_irq[i] = -1;

	/* Part A: Live kernel driver binds port 5 (non-shared, refcnt=-1) */
	int kirq = bind_evtchn_to_irqhandler_chip(5, false);
	assert(kirq == 5);
	struct irq_desc *live_kernel_desc = descs[5];
	struct irq_info *live_kernel_info = live_kernel_desc->chip_data;

	/* Userspace calls IOCTL_EVTCHN_BIND_STATIC(port=5) */
	int rc = bind_evtchn_to_irqhandler_chip(5, true);
	assert(rc == -16);

	/* Kernel driver later receives interrupt / accesses live_kernel_info:
	 * Pre-fix: ASan heap-use-after-free because unbind_from_irq() freed live_kernel_info & desc! */
	assert(live_kernel_info->evtchn == 5 && live_kernel_desc->handlers == 1);

	/* Part B: fd1 binds port 7 (refcnt=1), fd2 binds port 7 statically */
	int uirq1 = bind_evtchn_to_irqhandler_chip(7, true);
	assert(uirq1 == 7 && evtchn_make_refcounted(7, false) == 0);
	int uirq2 = bind_evtchn_to_irqhandler_chip(7, true);
	assert(uirq2 == 7 && evtchn_make_refcounted(7, true) == 0);
	struct irq_info *shared_info = descs[7]->chip_data;

	/* fd1 unbinds port 7: pre-fix refcnt dropped 1->0 and freed shared_info while fd2 holds it! */
	descs[7]->handlers--;
	unbind_from_irq(7);
	assert(shared_info->evtchn == 7 && shared_info->refcnt == 1);

	/* Clean teardown */
	descs[7]->handlers--;
	unbind_from_irq(7);
	descs[5]->handlers--;
	unbind_from_irq(5);
	printf("W2-4-05 PASS\n");
	return 0;
}
