#ifndef H_INTERNAL_H
#define H_INTERNAL_H

#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>
#include <sys/time.h>
#include <poll.h>

#include "libxl_osdeps.h"
#include "libxl_internal.h"

#define H_WORK_ROOT "/tmp/libxl-harness"
#define H_SANDBOX_ROOT H_WORK_ROOT "/work/sandbox"
#define H_FAKESYS_PCI H_SANDBOX_ROOT "/fakesys/bus/pci"

#define H_DOM_DOM0 0U
#define H_DOM_H1   5U
#define H_DOM_S1   6U
#define H_DOM_H2   7U

#define H_P1_DOM   0x0000U
#define H_P1_BUS   0x04U
#define H_P1_DEV   0x00U
#define H_P1_FUNC  0x0U
#define H_P1_BDF   "0000:04:00.0"
#define H_P1_XSP   "0000-04-00-0"
#define H_P1_IOMEM_START_MFN  0xfd000UL
#define H_P1_IOMEM_NR_MFNS    4UL
#define H_P1_IOPORT_START     0xd000U
#define H_P1_IOPORT_NR        0x20U
#define H_P1_IRQ              18U

#define H_P2_DOM   0x0000U
#define H_P2_BUS   0x03U
#define H_P2_DEV   0x00U
#define H_P2_FUNC  0x0U
#define H_P2_BDF   "0000:03:00.0"
#define H_P2_XSP   "0000-03-00-0"
#define H_P2_QDEV  "pci-pt-03_00.0"
#define H_P2_IOMEM_START_MFN  0xfe000UL
#define H_P2_IOMEM_NR_MFNS    16UL
#define H_P2_IOPORT_START     0xe000U
#define H_P2_IOPORT_NR        0x40U
#define H_P2_IRQ              17U

#define H_M0_DOM   0x0000U
#define H_M0_BUS   0x05U
#define H_M0_DEV   0x00U
#define H_M0_FUNC  0x0U
#define H_M0_BDF   "0000:05:00.0"
#define H_M0_XSP   "0000-05-00-0"
#define H_M0_IOMEM_START_MFN  0xff000UL
#define H_M0_IOMEM_NR_MFNS    16UL
#define H_M0_IOPORT_START     0xf000U
#define H_M0_IOPORT_NR        0x20U
#define H_M0_IRQ              19U

#define H_M1_DOM   0x0000U
#define H_M1_BUS   0x05U
#define H_M1_DEV   0x00U
#define H_M1_FUNC  0x1U
#define H_M1_BDF   "0000:05:00.1"
#define H_M1_XSP   "0000-05-00-1"
#define H_M1_IOMEM_START_MFN  0xff100UL
#define H_M1_IOMEM_NR_MFNS    16UL
#define H_M1_IOPORT_START     0xf100U
#define H_M1_IOPORT_NR        0x20U
#define H_M1_IRQ              20U

static inline uint32_t h_encode_sbdf(unsigned int dom, unsigned int bus,
                                     unsigned int dev, unsigned int func)
{
    return (dom << 16) | ((bus & 0xffU) << 8) | ((dev & 0x1fU) << 3) | (func & 0x7U);
}

void h_unexpected_call(const char *name) __attribute__((noreturn));

void h_time_init(void);
void h_time_now(struct timeval *tv);
int64_t h_time_now_us(void);
int64_t h_time_elapsed_ms(void);
void h_time_advance_to_us(int64_t abs_us);
void h_time_advance_us(int64_t delta_us);
int64_t h_tv_to_us(const struct timeval *tv);

typedef void (*h_deferred_fn)(void *arg);

typedef struct h_loop_stats {
    int steps;
    int etimes_violations;
    int etimes_first_step;
    char etimes_first_reason[256];
    int fd_dispatches;
    int timeout_dispatches;
    int deferred_dispatches;
} h_loop_stats;

void h_osevent_register(libxl_ctx *ctx, const libxl_osevent_hooks *hooks, void *user);
void h_osevent_fire_fd(libxl_ctx *ctx, void *for_libxl, int fd, short events, short revents);
void h_osevent_fire_timeout(libxl_ctx *ctx, void *for_libxl);
int h_device_pci_add(libxl_ctx *ctx, uint32_t domid, libxl_device_pci *pci,
                     const libxl_asyncop_how *ao_how);

void h_loop_init(void);
void h_loop_install_alarm(unsigned int seconds);
void h_loop_register_libxl(libxl_ctx *ctx);
void h_loop_schedule_deferred_ms(int64_t delay_ms, h_deferred_fn fn, void *arg);
void h_loop_run_deferred_until_us(int64_t target_us);
int h_loop_run_until_done(libxl_ctx *ctx, const volatile int *done_flag, int max_steps);
int h_loop_run_until_idle(libxl_ctx *ctx, int max_steps);
void h_loop_check_etimes_now(libxl_ctx *ctx, const char *where);
const h_loop_stats *h_loop_get_stats(void);
void h_loop_reset(void);

#define H_XC_MAX_RANGES 128
#define H_XC_MAX_IRQS   64
#define H_XC_MAX_DEVS   32

typedef struct h_u64_range {
    uint64_t start;
    uint64_t end;
} h_u64_range;

typedef struct h_xc_dom_perms {
    h_u64_range iomem[H_XC_MAX_RANGES];
    int nr_iomem;
    h_u64_range ioport[H_XC_MAX_RANGES];
    int nr_ioport;
    uint32_t irqs[H_XC_MAX_IRQS];
    int nr_irqs;
    int pirqs[H_XC_MAX_IRQS];
    int nr_pirqs;
    uint32_t assigned[H_XC_MAX_DEVS];
    int nr_assigned;
} h_xc_dom_perms;

void h_xc_reset(void);
void h_xc_seed_p1_for_stubdom(void);
void h_xc_add_p2_to_perms(h_xc_dom_perms *p);
void h_xc_add_m0_to_perms(h_xc_dom_perms *p);
void h_xc_clear_call_log(void);
void h_xc_print_call_log(void);
void h_xc_set_fail_assign(uint32_t domid, uint32_t sbdf, int err_errno);
bool h_xc_get_dom_perms(uint32_t domid, h_xc_dom_perms *out);
bool h_xc_perms_equal(const h_xc_dom_perms *a, const h_xc_dom_perms *b);
void h_xc_print_perms(const char *tag, uint32_t domid, const h_xc_dom_perms *p);
int h_xc_count_calls_for_dom(uint32_t domid);
int h_xc_count_revokes_for_dom(uint32_t domid);
bool h_xc_was_assigned(uint32_t domid, uint32_t sbdf);

void h_xs_reset(void);
void h_xs_seed_common(bool empty_stub);
void h_xs_set_actor_enabled(bool enabled);
void h_xs_direct_write(const char *path, const char *val);
void h_xs_direct_rm(const char *path);
const char *h_xs_direct_read(const char *path);
bool h_xs_direct_exists(const char *path);
void h_xs_dump(const char *prefix);

void h_sys_setup(void);

typedef enum h_qmp_reply_kind {
    H_QMP_REPLY_OK = 0,
    H_QMP_REPLY_ERROR,
    H_QMP_REPLY_GARBAGE,
    H_QMP_REPLY_NONE,
} h_qmp_reply_kind;

typedef struct h_qmp_action {
    h_qmp_reply_kind reply;
    const char *error_class;
    const char *error_desc;
    int close_after_ms;
    int garbage_after_ms;
    const char *garbage_bytes;
} h_qmp_action;

typedef h_qmp_action (*h_qmp_policy_fn)(int conn_index,
                                        const char *cmd,
                                        int nth_of_cmd_on_conn,
                                        void *opaque);

typedef struct h_qmp_stats {
    int accepts;
    int closes;
    int total_cmds;
    int device_add_cmds;
    int query_pci_cmds;
    int query_version_cmds;
    int qmp_caps_cmds;
    char cmd_log[64][64];
    int cmd_conn[64];
    int cmd_log_len;
} h_qmp_stats;

int h_qmp_server_start(uint32_t domid, h_qmp_policy_fn policy, void *opaque);
void h_qmp_server_stop(void);
int h_qmp_collect_pollfds(struct pollfd *pfds, int max_pfds);
bool h_qmp_dispatch_pollfds(const struct pollfd *pfds, int nfds);
const h_qmp_stats *h_qmp_get_stats(void);

#endif
