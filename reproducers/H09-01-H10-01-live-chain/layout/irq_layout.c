#include <linux/module.h>
#include <linux/stddef.h>
#include <linux/rcupdate.h>
#include <linux/spinlock.h>
#include <xen/interface/event_channel.h>
#include <xen/xenbus.h>
struct h10_irq_info {
 struct list_head list;
 struct list_head eoi_list;
 struct rcu_work rwork;
 short refcnt;
 u8 spurious_cnt;
 u8 is_accounted;
 short type;
 u8 mask_reason;
 u8 is_active;
 unsigned irq;
 evtchn_port_t evtchn;
 unsigned short cpu;
 unsigned short eoi_cpu;
 unsigned int irq_epoch;
 u64 eoi_time;
 raw_spinlock_t lock;
 bool is_static;
 union {
  unsigned short virq;
  int ipi;
  struct { unsigned short pirq; unsigned short gsi; unsigned char vector; unsigned char flags; uint16_t domid; } pirq;
  struct xenbus_device *interdomain;
 } u;
};
const unsigned long h10_irq_size = sizeof(struct h10_irq_info);
const unsigned long h10_irq_evtchn = offsetof(struct h10_irq_info, evtchn);
const unsigned long h10_irq_is_active = offsetof(struct h10_irq_info, is_active);
const unsigned long h10_irq_interdomain = offsetof(struct h10_irq_info, u.interdomain);
MODULE_LICENSE("GPL");
