#ifndef U22_RT_H
#define U22_RT_H
#include <stdint.h>
#include <stddef.h>

void u22_rt_init(void);
void u22_diag(const char *fmt, ...) __attribute__((format(printf, 1, 2)));
void u22_input_begin(const uint8_t *stream, size_t len, const size_t *rec_end, int n_rec);
void u22_input_end(int normal_end);
void u22_vin_limit_record(int k);
void u22_vin_limit_all(void);
void u22_time_advance(unsigned ms);
void u22_agent_stall(int on);
void u22_vin_inject(const void *p, size_t n);

/* called for every complete message the code under test wrote to the vchan; may narrow
 * the byte range that is exempt from the uninitialised-pattern scan; return 1 to skip all */
typedef int (*u22_out_hook_fn)(uint32_t type, uint32_t window, uint32_t len, const uint8_t *body,
                               size_t *skip_from, size_t *skip_to);
extern u22_out_hook_fn u22_out_hook;

extern unsigned long u22_n_exit, u22_n_xfatal, u22_n_system, u22_n_fork, u22_n_notify,
       u22_n_leak_normal, u22_n_out_msgs, u22_n_out_bytes, u22_n_cut;
extern int u22_policy_allow;
#endif
