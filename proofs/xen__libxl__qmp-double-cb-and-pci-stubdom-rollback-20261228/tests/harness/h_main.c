#include "h_internal.h"

#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define H_MAX_LOOP_STEPS 100000
#define H_S1_BE_PATH "/local/domain/0/backend/pci/6/0"

typedef struct h_opts {
    const char *scenario;
    const char *label;
    bool empty_stub;
    int eof_delay_ms;
} h_opts;

typedef struct h_ao_waiter {
    volatile int done;
    int rc;
} h_ao_waiter;

static void ao_complete_cb(libxl_ctx *ctx, int rc, void *for_callback)
{
    (void)ctx;
    h_ao_waiter *w = (h_ao_waiter *)for_callback;
    w->rc = rc;
    w->done = 1;
}

static xentoollog_level parse_log_level(void)
{
    const char *s = getenv("H_LOG");
    if (!s || !s[0])
        return XTL_WARN;
    if (strcmp(s, "DEBUG") == 0)
        return XTL_DEBUG;
    if (strcmp(s, "VERBOSE") == 0)
        return XTL_VERBOSE;
    if (strcmp(s, "DETAIL") == 0)
        return XTL_DETAIL;
    if (strcmp(s, "PROGRESS") == 0)
        return XTL_PROGRESS;
    if (strcmp(s, "INFO") == 0)
        return XTL_INFO;
    if (strcmp(s, "NOTICE") == 0)
        return XTL_NOTICE;
    if (strcmp(s, "WARN") == 0)
        return XTL_WARN;
    if (strcmp(s, "ERROR") == 0)
        return XTL_ERROR;
    return XTL_WARN;
}

static libxl_ctx *setup_common_ctx(bool empty_stub, xentoollog_logger_stdiostream **lg_out)
{
    h_loop_init();
    h_xc_reset();
    h_xs_reset();
    h_sys_setup();
    h_xs_seed_common(empty_stub);
    if (!empty_stub)
        h_xc_seed_p1_for_stubdom();
    h_xc_clear_call_log();

    xentoollog_logger_stdiostream *lg =
        xtl_createlogger_stdiostream(stderr, parse_log_level(), 0);
    if (!lg) {
        fprintf(stderr, "xtl_createlogger_stdiostream failed\n");
        abort();
    }
    libxl_ctx *ctx = NULL;
    int rc = libxl_ctx_alloc(&ctx, LIBXL_VERSION, 0, (xentoollog_logger *)lg);
    if (rc) {
        fprintf(stderr, "libxl_ctx_alloc failed: %d\n", rc);
        abort();
    }
    h_loop_register_libxl(ctx);
    *lg_out = lg;
    return ctx;
}

static void teardown_ctx(libxl_ctx *ctx, xentoollog_logger_stdiostream *lg)
{
    h_qmp_server_stop();
    if (ctx)
        libxl_ctx_free(ctx);
    if (lg)
        xtl_logger_destroy((xentoollog_logger *)lg);
    h_xs_reset();
}

static void init_pci_p2(libxl_device_pci *pci)
{
    libxl_device_pci_init(pci);
    pci->domain = H_P2_DOM;
    pci->bus = H_P2_BUS;
    pci->dev = H_P2_DEV;
    pci->func = H_P2_FUNC;
}

static void init_pci_m0_all(libxl_device_pci *pci)
{
    libxl_device_pci_init(pci);
    pci->domain = H_M0_DOM;
    pci->bus = H_M0_BUS;
    pci->dev = H_M0_DEV;
    pci->func = H_M0_FUNC;
    pci->vdevfn = PCI_DEVFN(5, 0);
    pci->vfunc_mask = LIBXL_PCI_FUNC_ALL;
}

static int report_result(const char *label, bool ok, const char *why)
{
    if (ok) {
        printf("SCENARIO %s: PASS\n", label);
        fflush(stdout);
        return 0;
    }
    printf("SCENARIO %s: FAIL %s\n", label, why ? why : "assertion failed");
    fflush(stdout);
    return 1;
}

static void append_fail(char *buf, size_t sz, const char *msg)
{
    size_t cur = strlen(buf);
    if (cur == 0)
        snprintf(buf, sz, "%s", msg);
    else
        snprintf(buf + cur, sz - cur, "; %s", msg);
}

static bool is_qmp_error_code(int rc)
{
    return rc == ERROR_QMP_GENERIC_ERROR ||
           rc == ERROR_QMP_COMMAND_NOT_FOUND ||
           rc == ERROR_QMP_DEVICE_NOT_ACTIVE ||
           rc == ERROR_QMP_DEVICE_NOT_FOUND;
}

typedef struct qmp_unit_obs {
    int cb_count;
    int cb_rcs[16];
    int cb_states[16];
} qmp_unit_obs;

typedef struct qmp_unit_state {
    libxl__ao *ao;
    libxl__ev_qmp qmp;
    qmp_unit_obs *obs;
    int mode;
    int send_target;
    int phase;
    int second_send_rc;
} qmp_unit_state;

static void qmp_unit_cb(libxl__egc *egc, libxl__ev_qmp *qmp,
                        const libxl__json_object *response, int rc)
{
    STATE_AO_GC(qmp->ao);
    (void)response;
    qmp_unit_state *st = CONTAINER_OF(qmp, *st, qmp);
    int idx = st->obs->cb_count++;
    if (idx < 16) {
        st->obs->cb_rcs[idx] = rc;
        st->obs->cb_states[idx] = (int)qmp->state;
    }

    if (st->mode == 1) {
        if (st->phase == 2) {
            libxl__ev_qmp_dispose(gc, qmp);
            libxl__ao_complete(egc, st->ao, rc);
        }
    } else if (st->mode == 2) {
        if (rc) {
            libxl__ev_qmp_dispose(gc, qmp);
            libxl__ao_complete(egc, st->ao, rc);
            return;
        }
        if (st->obs->cb_count < st->send_target) {
            int s_rc = libxl__ev_qmp_send(egc, qmp, "query-version", NULL);
            if (s_rc) {
                libxl__ev_qmp_dispose(gc, qmp);
                libxl__ao_complete(egc, st->ao, s_rc);
            }
        } else {
            libxl__ev_qmp_dispose(gc, qmp);
            libxl__ao_complete(egc, st->ao, 0);
        }
    }
}

static int start_qmp_unit_ao(libxl_ctx *ctx, uint32_t domid,
                             const libxl_asyncop_how *ao_how,
                             int mode, int send_target,
                             qmp_unit_obs *obs,
                             qmp_unit_state **st_out)
{
    AO_CREATE(ctx, domid, ao_how);
    qmp_unit_state *st;
    GCNEW(st);
    st->ao = ao;
    st->obs = obs;
    st->mode = mode;
    st->send_target = send_target;
    st->phase = 1;
    libxl__ev_qmp_init(&st->qmp);
    st->qmp.ao = ao;
    st->qmp.domid = domid;
    st->qmp.payload_fd = -1;
    st->qmp.callback = qmp_unit_cb;
    *st_out = st;

    int rc = libxl__ev_qmp_send(egc, &st->qmp, "query-version", NULL);
    if (rc) {
        libxl__ev_qmp_dispose(gc, &st->qmp);
        libxl__ao_complete(egc, ao, rc);
    }
    return AO_INPROGRESS;
}

static int qmp_unit_send_again(libxl_ctx *ctx, qmp_unit_state *st)
{
    EGC_INIT(ctx);
    CTX_LOCK;
    st->phase = 2;
    int rc = libxl__ev_qmp_send(egc, &st->qmp, "query-version", NULL);
    st->second_send_rc = rc;
    if (rc) {
        libxl__ev_qmp_dispose(gc, &st->qmp);
        libxl__ao_complete(egc, st->ao, rc);
    }
    CTX_UNLOCK_EGC_FREE;
    return rc;
}

static void qmp_unit_finish_ao(libxl_ctx *ctx, qmp_unit_state *st, int rc)
{
    EGC_INIT(ctx);
    CTX_LOCK;
    libxl__ev_qmp_dispose(gc, &st->qmp);
    libxl__ao_complete(egc, st->ao, rc);
    CTX_UNLOCK_EGC_FREE;
}

static h_qmp_action pol_once_after_eof(int conn_index, const char *cmd,
                                       int nth, void *opaque)
{
    (void)cmd;
    (void)nth;
    (void)opaque;
    h_qmp_action a = {
        .reply = H_QMP_REPLY_OK,
        .close_after_ms = (conn_index == 1) ? 500 : -1,
        .garbage_after_ms = -1,
    };
    return a;
}

static int run_qmp_once_after_eof(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    if (h_qmp_server_start(H_DOM_H1, pol_once_after_eof, NULL) < 0)
        abort();

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    qmp_unit_obs obs;
    memset(&obs, 0, sizeof(obs));
    qmp_unit_state *st = NULL;
    int s_rc = start_qmp_unit_ao(ctx, H_DOM_H1, &how, 1, 1, &obs, &st);
    if (s_rc != 0)
        append_fail(fail, sizeof(fail), "start_qmp_unit_ao failed");

    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);
    int p1_cbs = obs.cb_count;
    int p1_state = (int)st->qmp.state;
    int p1_rc0 = (p1_cbs >= 1) ? obs.cb_rcs[0] : -999;
    int p1_rc1 = (p1_cbs >= 2) ? obs.cb_rcs[1] : 0;

    int p2_send_rc = qmp_unit_send_again(ctx, st);
    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle2_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    const h_qmp_stats *qs = h_qmp_get_stats();
    const h_loop_stats *ls = h_loop_get_stats();

    printf("KEY phase1_cb_count %d\n", p1_cbs);
    printf("KEY phase1_state %d\n", p1_state);
    printf("KEY phase1_rc0 %d\n", p1_rc0);
    printf("KEY phase1_rc1 %d\n", p1_rc1);
    printf("KEY phase2_send_rc %d\n", p2_send_rc);
    printf("KEY total_cb_count %d\n", obs.cb_count);
    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY ao_rc %d\n", w.rc);
    printf("KEY qmp_accepts %d\n", qs->accepts);
    printf("KEY qmp_closes %d\n", qs->closes);
    printf("KEY qmp_query_version_cmds %d\n", qs->query_version_cmds);
    printf("KEY etimes_violations %d\n", ls->etimes_violations);
    printf("KEY elapsed_ms %lld\n", (long long)h_time_elapsed_ms());

    if (idle_rc != 0 || done_rc != 0 || idle2_rc != 0)
        append_fail(fail, sizeof(fail), "loop did not complete/idle");
    if (p1_cbs != 1)
        append_fail(fail, sizeof(fail), "phase1_cb_count != 1 (double callback on EOF while Connected)");
    if (p1_rc0 != 0)
        append_fail(fail, sizeof(fail), "phase1 first reply rc != 0");
    if (p1_state != (int)qmp_state_disconnected)
        append_fail(fail, sizeof(fail), "phase1 ev state != qmp_state_disconnected");
    if (p2_send_rc != 0 || !w.done || w.rc != 0)
        append_fail(fail, sizeof(fail), "phase2 reuse send failed");
    if (qs->accepts != 2)
        append_fail(fail, sizeof(fail), "expected 2 QMP accepts across reconnect");
    if (obs.cb_count != 2)
        append_fail(fail, sizeof(fail), "total_cb_count != 2");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static h_qmp_action pol_always_ok(int conn_index, const char *cmd,
                                  int nth, void *opaque)
{
    (void)conn_index;
    (void)cmd;
    (void)nth;
    (void)opaque;
    h_qmp_action a = {
        .reply = H_QMP_REPLY_OK,
        .close_after_ms = -1,
        .garbage_after_ms = -1,
    };
    return a;
}

static int run_qmp_multi_command_reuse(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    if (h_qmp_server_start(H_DOM_H1, pol_always_ok, NULL) < 0)
        abort();

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    qmp_unit_obs obs;
    memset(&obs, 0, sizeof(obs));
    qmp_unit_state *st = NULL;
    start_qmp_unit_ao(ctx, H_DOM_H1, &how, 2, 3, &obs, &st);

    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    const h_qmp_stats *qs = h_qmp_get_stats();
    const h_loop_stats *ls = h_loop_get_stats();

    int cb_count = obs.cb_count;
    bool all_rc_zero = (cb_count == 3);
    for (int i = 0; i < cb_count && i < 16; i++) {
        if (obs.cb_rcs[i] != 0)
            all_rc_zero = false;
    }

    printf("KEY cb_count %d\n", cb_count);
    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY ao_rc %d\n", w.rc);
    printf("KEY qmp_accepts %d\n", qs->accepts);
    printf("KEY qmp_query_version_cmds %d\n", qs->query_version_cmds);
    printf("KEY qmp_total_cmds %d\n", qs->total_cmds);
    printf("KEY etimes_violations %d\n", ls->etimes_violations);

    if (done_rc != 0 || idle_rc != 0 || !w.done || w.rc != 0)
        append_fail(fail, sizeof(fail), "AO did not succeed");
    if (cb_count != 3 || !all_rc_zero)
        append_fail(fail, sizeof(fail), "expected 3 successful callbacks");
    if (qs->accepts != 1)
        append_fail(fail, sizeof(fail), "expected single QMP accept");
    if (qs->query_version_cmds != 3)
        append_fail(fail, sizeof(fail), "expected 3 query-version cmds");
    if (qs->cmd_log_len != 4 ||
        strcmp(qs->cmd_log[0], "qmp_capabilities") != 0 ||
        strcmp(qs->cmd_log[1], "query-version") != 0 ||
        strcmp(qs->cmd_log[2], "query-version") != 0 ||
        strcmp(qs->cmd_log[3], "query-version") != 0)
        append_fail(fail, sizeof(fail), "unexpected command order");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static h_qmp_action pol_close_while_pending(int conn_index, const char *cmd,
                                            int nth, void *opaque)
{
    (void)conn_index;
    (void)cmd;
    (void)nth;
    (void)opaque;
    h_qmp_action a = {
        .reply = H_QMP_REPLY_NONE,
        .close_after_ms = 200,
        .garbage_after_ms = -1,
    };
    return a;
}

static int run_qmp_error_while_pending(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    if (h_qmp_server_start(H_DOM_H1, pol_close_while_pending, NULL) < 0)
        abort();

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    qmp_unit_obs obs;
    memset(&obs, 0, sizeof(obs));
    qmp_unit_state *st = NULL;
    start_qmp_unit_ao(ctx, H_DOM_H1, &how, 3, 1, &obs, &st);

    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);
    int cb_count = obs.cb_count;
    int cb_rc0 = (cb_count >= 1) ? obs.cb_rcs[0] : -999;
    int cb_st0 = (cb_count >= 1) ? obs.cb_states[0] : -1;
    int end_state = (int)st->qmp.state;

    qmp_unit_finish_ao(ctx, st, cb_rc0);
    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle2_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    const h_loop_stats *ls = h_loop_get_stats();

    printf("KEY cb_count %d\n", cb_count);
    printf("KEY cb_rc0 %d\n", cb_rc0);
    printf("KEY cb_state0 %d\n", cb_st0);
    printf("KEY end_state %d\n", end_state);
    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY etimes_violations %d\n", ls->etimes_violations);

    if (idle_rc != 0 || done_rc != 0 || idle2_rc != 0 || !w.done)
        append_fail(fail, sizeof(fail), "loop did not complete");
    if (cb_count != 1)
        append_fail(fail, sizeof(fail), "cb_count != 1");
    if (cb_rc0 != ERROR_PROTOCOL_ERROR_QMP)
        append_fail(fail, sizeof(fail), "rc != ERROR_PROTOCOL_ERROR_QMP");
    if (end_state != (int)qmp_state_disconnected)
        append_fail(fail, sizeof(fail), "ev not disconnected");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static h_qmp_action pol_error_then_garbage(int conn_index, const char *cmd,
                                           int nth, void *opaque)
{
    (void)conn_index;
    (void)cmd;
    (void)nth;
    (void)opaque;
    h_qmp_action a = {
        .reply = H_QMP_REPLY_ERROR,
        .error_class = "GenericError",
        .error_desc = "mock",
        .close_after_ms = -1,
        .garbage_after_ms = 500,
        .garbage_bytes = "{{{not-valid-json\r\n",
    };
    return a;
}

static int run_qmp_error_reply_then_garbage(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    if (h_qmp_server_start(H_DOM_H1, pol_error_then_garbage, NULL) < 0)
        abort();

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    qmp_unit_obs obs;
    memset(&obs, 0, sizeof(obs));
    qmp_unit_state *st = NULL;
    start_qmp_unit_ao(ctx, H_DOM_H1, &how, 3, 1, &obs, &st);

    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);
    int cb_count = obs.cb_count;
    int cb_rc0 = (cb_count >= 1) ? obs.cb_rcs[0] : -999;
    int cb_st0 = (cb_count >= 1) ? obs.cb_states[0] : -1;
    int cb_rc1 = (cb_count >= 2) ? obs.cb_rcs[1] : 0;
    int end_state = (int)st->qmp.state;

    qmp_unit_finish_ao(ctx, st, cb_rc0);
    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle2_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    const h_loop_stats *ls = h_loop_get_stats();

    printf("KEY cb_count %d\n", cb_count);
    printf("KEY cb_rc0 %d\n", cb_rc0);
    printf("KEY cb_state0 %d\n", cb_st0);
    printf("KEY cb_rc1 %d\n", cb_rc1);
    printf("KEY end_state %d\n", end_state);
    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY etimes_violations %d\n", ls->etimes_violations);

    if (idle_rc != 0 || done_rc != 0 || idle2_rc != 0 || !w.done)
        append_fail(fail, sizeof(fail), "loop did not complete");
    if (cb_count != 1)
        append_fail(fail, sizeof(fail), "cb_count != 1 (second callback on garbage while Connected)");
    if (!is_qmp_error_code(cb_rc0))
        append_fail(fail, sizeof(fail), "first rc is not ERROR_QMP_*");
    if (cb_st0 != (int)qmp_state_connected)
        append_fail(fail, sizeof(fail), "ev was not Connected at first callback");
    if (end_state != (int)qmp_state_disconnected)
        append_fail(fail, sizeof(fail), "ev not disconnected after garbage");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

typedef struct eof_policy_cfg {
    int eof_delay_ms;
} eof_policy_cfg;

static h_qmp_action pol_device_add_err_then_eof(int conn_index, const char *cmd,
                                                int nth, void *opaque)
{
    eof_policy_cfg *cfg = (eof_policy_cfg *)opaque;
    h_qmp_action a = {
        .reply = H_QMP_REPLY_OK,
        .error_class = "GenericError",
        .error_desc = "mock",
        .close_after_ms = -1,
        .garbage_after_ms = -1,
    };
    if (strcmp(cmd, "device_add") == 0 && conn_index == 1) {
        a.reply = H_QMP_REPLY_ERROR;
        if (nth == 1)
            a.close_after_ms = cfg->eof_delay_ms;
    }
    return a;
}

static int run_pci_add_device_add_error_then_eof(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    eof_policy_cfg cfg = { .eof_delay_ms = o->eof_delay_ms };
    if (h_qmp_server_start(H_DOM_H1, pol_device_add_err_then_eof, &cfg) < 0)
        abort();

    libxl_device_pci pci;
    init_pci_p2(&pci);

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    int rc = h_device_pci_add(ctx, H_DOM_H1, &pci, &how);
    libxl_device_pci_dispose(&pci);
    if (rc != 0)
        append_fail(fail, sizeof(fail), "libxl_device_pci_add immediate error");

    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    const h_qmp_stats *qs = h_qmp_get_stats();
    const h_loop_stats *ls = h_loop_get_stats();

    int expected_device_adds = 2 + (o->eof_delay_ms / 1000);

    printf("KEY eof_delay_ms %d\n", o->eof_delay_ms);
    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY ao_rc %d\n", w.rc);
    printf("KEY qmp_accepts %d\n", qs->accepts);
    printf("KEY qmp_device_add_cmds %d\n", qs->device_add_cmds);
    printf("KEY qmp_query_pci_cmds %d\n", qs->query_pci_cmds);
    printf("KEY expected_device_adds %d\n", expected_device_adds);
    printf("KEY etimes_violations %d\n", ls->etimes_violations);
    printf("KEY elapsed_ms %lld\n", (long long)h_time_elapsed_ms());
    fflush(stdout);

    if (done_rc != 0 || idle_rc != 0)
        append_fail(fail, sizeof(fail), "loop did not complete/idle");
    if (!w.done || w.rc != 0)
        append_fail(fail, sizeof(fail), "pci add did not complete with rc == 0");
    if (qs->accepts != 2)
        append_fail(fail, sizeof(fail), "expected 2 QMP connections");
    if (qs->device_add_cmds != expected_device_adds)
        append_fail(fail, sizeof(fail), "unexpected device_add command count");
    if (qs->query_pci_cmds != 1)
        append_fail(fail, sizeof(fail), "expected 1 query-pci command");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), ls->etimes_first_reason);

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static h_qmp_action pol_device_add_always_err(int conn_index, const char *cmd,
                                              int nth, void *opaque)
{
    (void)conn_index;
    (void)nth;
    (void)opaque;
    h_qmp_action a = {
        .reply = (strcmp(cmd, "device_add") == 0) ? H_QMP_REPLY_ERROR : H_QMP_REPLY_OK,
        .error_class = "GenericError",
        .error_desc = "mock",
        .close_after_ms = -1,
        .garbage_after_ms = -1,
    };
    return a;
}

static void check_s1_backend_restored(bool empty_stub, char *fail, size_t fail_sz)
{
    bool be_exists = h_xs_direct_exists(H_S1_BE_PATH);
    const char *num_devs = h_xs_direct_read(H_S1_BE_PATH "/num_devs");
    const char *dev0 = h_xs_direct_read(H_S1_BE_PATH "/dev-0");
    const char *dev1 = h_xs_direct_read(H_S1_BE_PATH "/dev-1");
    const char *p1_dom = h_xs_direct_read("/libxl/pci/" H_P1_XSP "/domid");
    const char *p2_dom = h_xs_direct_read("/libxl/pci/" H_P2_XSP "/domid");

    printf("KEY xs_be_exists %d\n", be_exists ? 1 : 0);
    printf("KEY xs_num_devs %s\n", num_devs ? num_devs : "NULL");
    printf("KEY xs_dev0 %s\n", dev0 ? dev0 : "NULL");
    printf("KEY xs_dev1 %s\n", dev1 ? dev1 : "NULL");
    printf("KEY xs_p1_domid %s\n", p1_dom ? p1_dom : "NULL");
    printf("KEY xs_p2_domid %s\n", p2_dom ? p2_dom : "NULL");

    if (p2_dom != NULL)
        append_fail(fail, fail_sz, "/libxl/pci/0000-03-00-0/domid still present");

    if (empty_stub) {
        if (be_exists)
            append_fail(fail, fail_sz, "empty-stub PCI backend still exists in xenstore");
    } else {
        if (!num_devs || strcmp(num_devs, "1") != 0)
            append_fail(fail, fail_sz, "S1 backend num_devs != 1");
        if (!dev0 || strcmp(dev0, H_P1_BDF) != 0)
            append_fail(fail, fail_sz, "S1 backend dev-0 != P1");
        if (dev1 != NULL)
            append_fail(fail, fail_sz, "S1 backend dev-1 (P2) still present");
        if (!p1_dom || strcmp(p1_dom, "5") != 0)
            append_fail(fail, fail_sz, "P1 /libxl/pci domid altered");
    }
}

static int run_stubdom_leak_guest_stage_fails(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    h_xc_dom_perms before_s1, after_s1;
    h_xc_get_dom_perms(H_DOM_S1, &before_s1);

    if (h_qmp_server_start(H_DOM_H1, pol_device_add_always_err, NULL) < 0)
        abort();

    libxl_device_pci pci;
    init_pci_p2(&pci);

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    int rc = h_device_pci_add(ctx, H_DOM_H1, &pci, &how);
    libxl_device_pci_dispose(&pci);
    if (rc != 0)
        append_fail(fail, sizeof(fail), "libxl_device_pci_add immediate error");

    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    h_xc_get_dom_perms(H_DOM_S1, &after_s1);
    const h_qmp_stats *qs = h_qmp_get_stats();
    const h_loop_stats *ls = h_loop_get_stats();

    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY rc %d\n", w.rc);
    printf("KEY qmp_device_add_cmds %d\n", qs->device_add_cmds);
    printf("KEY s1_perms_match_before %d\n", h_xc_perms_equal(&before_s1, &after_s1) ? 1 : 0);
    h_xc_print_perms("s1_before", H_DOM_S1, &before_s1);
    h_xc_print_perms("s1_after", H_DOM_S1, &after_s1);
    check_s1_backend_restored(o->empty_stub, fail, sizeof(fail));
    printf("KEY etimes_violations %d\n", ls->etimes_violations);
    printf("KEY elapsed_ms %lld\n", (long long)h_time_elapsed_ms());
    h_xc_print_call_log();

    if (done_rc != 0 || idle_rc != 0 || !w.done)
        append_fail(fail, sizeof(fail), "loop did not complete");
    if (w.rc == 0)
        append_fail(fail, sizeof(fail), "expected failure rc != 0");
    if (!h_xc_perms_equal(&before_s1, &after_s1))
        append_fail(fail, sizeof(fail), "S1 leaked P2 permissions");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static int run_stubdom_leak_wait_timeout(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    h_xs_set_actor_enabled(false);

    h_xc_dom_perms before_s1, after_s1;
    h_xc_get_dom_perms(H_DOM_S1, &before_s1);

    if (h_qmp_server_start(H_DOM_H1, pol_always_ok, NULL) < 0)
        abort();

    libxl_device_pci pci;
    init_pci_p2(&pci);

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    int rc = h_device_pci_add(ctx, H_DOM_H1, &pci, &how);
    libxl_device_pci_dispose(&pci);
    if (rc != 0)
        append_fail(fail, sizeof(fail), "libxl_device_pci_add immediate error");

    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    h_xc_get_dom_perms(H_DOM_S1, &after_s1);
    const h_loop_stats *ls = h_loop_get_stats();

    const char *num_devs = h_xs_direct_read(H_S1_BE_PATH "/num_devs");
    const char *state = h_xs_direct_read(H_S1_BE_PATH "/state");
    const char *p2_dom = h_xs_direct_read("/libxl/pci/" H_P2_XSP "/domid");

    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY rc %d\n", w.rc);
    printf("KEY s1_perms_match_before %d\n", h_xc_perms_equal(&before_s1, &after_s1) ? 1 : 0);
    h_xc_print_perms("s1_before", H_DOM_S1, &before_s1);
    h_xc_print_perms("s1_after", H_DOM_S1, &after_s1);
    printf("KEY xs_be_exists %d\n", h_xs_direct_exists(H_S1_BE_PATH) ? 1 : 0);
    printf("KEY xs_num_devs %s\n", num_devs ? num_devs : "NULL");
    printf("KEY xs_state %s\n", state ? state : "NULL");
    printf("KEY xs_p2_domid %s\n", p2_dom ? p2_dom : "NULL");
    printf("KEY etimes_violations %d\n", ls->etimes_violations);
    printf("KEY elapsed_ms %lld\n", (long long)h_time_elapsed_ms());
    h_xc_print_call_log();

    if (done_rc != 0 || idle_rc != 0 || !w.done)
        append_fail(fail, sizeof(fail), "loop did not complete");
    if (w.rc == 0)
        append_fail(fail, sizeof(fail), "expected timeout rc != 0");
    if (w.rc != ERROR_TIMEDOUT)
        append_fail(fail, sizeof(fail), "expected original ERROR_TIMEDOUT");
    if (!h_xc_perms_equal(&before_s1, &after_s1))
        append_fail(fail, sizeof(fail), "S1 leaked P2 permissions after wait timeout");
    if (p2_dom != NULL)
        append_fail(fail, sizeof(fail), "/libxl/pci/0000-03-00-0/domid still present");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static int run_stubdom_add_success_regression(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    h_xc_dom_perms expected_s1, after_s1;
    h_xc_get_dom_perms(H_DOM_S1, &expected_s1);
    h_xc_add_p2_to_perms(&expected_s1);

    if (h_qmp_server_start(H_DOM_H1, pol_always_ok, NULL) < 0)
        abort();

    libxl_device_pci pci;
    init_pci_p2(&pci);

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    int rc = h_device_pci_add(ctx, H_DOM_H1, &pci, &how);
    libxl_device_pci_dispose(&pci);
    if (rc != 0)
        append_fail(fail, sizeof(fail), "libxl_device_pci_add immediate error");

    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    h_xc_get_dom_perms(H_DOM_S1, &after_s1);
    uint32_t p2_sbdf = h_encode_sbdf(H_P2_DOM, H_P2_BUS, H_P2_DEV, H_P2_FUNC);
    bool assigned = h_xc_was_assigned(H_DOM_H1, p2_sbdf);
    int s1_revokes = h_xc_count_revokes_for_dom(H_DOM_S1);
    int h1_revokes = h_xc_count_revokes_for_dom(H_DOM_H1);
    const char *num_devs = h_xs_direct_read(H_S1_BE_PATH "/num_devs");
    const char *dev0 = h_xs_direct_read(H_S1_BE_PATH "/dev-0");
    const char *dev1 = h_xs_direct_read(H_S1_BE_PATH "/dev-1");
    const char *p2_dom = h_xs_direct_read("/libxl/pci/" H_P2_XSP "/domid");
    const h_loop_stats *ls = h_loop_get_stats();

    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY rc %d\n", w.rc);
    printf("KEY s1_perms_match_expected %d\n", h_xc_perms_equal(&expected_s1, &after_s1) ? 1 : 0);
    printf("KEY h1_assigned_p2 %d\n", assigned ? 1 : 0);
    printf("KEY s1_revokes %d\n", s1_revokes);
    printf("KEY h1_revokes %d\n", h1_revokes);
    printf("KEY xs_num_devs %s\n", num_devs ? num_devs : "NULL");
    printf("KEY xs_dev0 %s\n", dev0 ? dev0 : "NULL");
    printf("KEY xs_dev1 %s\n", dev1 ? dev1 : "NULL");
    printf("KEY xs_p2_domid %s\n", p2_dom ? p2_dom : "NULL");
    h_xc_print_perms("s1_after", H_DOM_S1, &after_s1);
    printf("KEY etimes_violations %d\n", ls->etimes_violations);
    h_xc_print_call_log();

    if (done_rc != 0 || idle_rc != 0 || !w.done || w.rc != 0)
        append_fail(fail, sizeof(fail), "pci add did not succeed");
    if (!h_xc_perms_equal(&expected_s1, &after_s1))
        append_fail(fail, sizeof(fail), "S1 perms do not match expected P1+P2");
    if (!assigned)
        append_fail(fail, sizeof(fail), "xc_assign_device(5, P2) was not called");
    if (s1_revokes != 0 || h1_revokes != 0)
        append_fail(fail, sizeof(fail), "unexpected revocation call on success");
    if (o->empty_stub) {
        if (!num_devs || strcmp(num_devs, "1") != 0 || !dev0 || strcmp(dev0, H_P2_BDF) != 0)
            append_fail(fail, sizeof(fail), "empty-stub S1 backend expected num_devs=1 dev-0=P2");
    } else {
        if (!num_devs || strcmp(num_devs, "2") != 0 ||
            !dev0 || strcmp(dev0, H_P1_BDF) != 0 ||
            !dev1 || strcmp(dev1, H_P2_BDF) != 0)
            append_fail(fail, sizeof(fail), "S1 backend expected num_devs=2 dev-0=P1 dev-1=P2");
    }
    if (!p2_dom || strcmp(p2_dom, "5") != 0)
        append_fail(fail, sizeof(fail), "/libxl/pci/0000-03-00-0/domid != 5");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static int run_stubdom_early_failure_untouched(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    h_xs_direct_write("/libxl/pci/" H_P2_XSP "/domid", "5");

    h_xc_dom_perms before_s1, after_s1;
    h_xc_get_dom_perms(H_DOM_S1, &before_s1);

    if (h_qmp_server_start(H_DOM_H1, pol_always_ok, NULL) < 0)
        abort();

    libxl_device_pci pci;
    init_pci_p2(&pci);

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    int rc = h_device_pci_add(ctx, H_DOM_H1, &pci, &how);
    libxl_device_pci_dispose(&pci);
    if (rc != 0)
        append_fail(fail, sizeof(fail), "libxl_device_pci_add immediate error");

    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    h_xc_get_dom_perms(H_DOM_S1, &after_s1);
    int s1_calls = h_xc_count_calls_for_dom(H_DOM_S1);
    const char *num_devs = h_xs_direct_read(H_S1_BE_PATH "/num_devs");
    const char *dev0 = h_xs_direct_read(H_S1_BE_PATH "/dev-0");
    const char *p1_dom = h_xs_direct_read("/libxl/pci/" H_P1_XSP "/domid");
    const h_loop_stats *ls = h_loop_get_stats();

    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY rc %d\n", w.rc);
    printf("KEY s1_xc_calls %d\n", s1_calls);
    printf("KEY s1_perms_match_before %d\n", h_xc_perms_equal(&before_s1, &after_s1) ? 1 : 0);
    printf("KEY xs_num_devs %s\n", num_devs ? num_devs : "NULL");
    printf("KEY xs_dev0 %s\n", dev0 ? dev0 : "NULL");
    printf("KEY xs_p1_domid %s\n", p1_dom ? p1_dom : "NULL");
    printf("KEY etimes_violations %d\n", ls->etimes_violations);
    h_xc_print_call_log();

    if (done_rc != 0 || idle_rc != 0 || !w.done)
        append_fail(fail, sizeof(fail), "loop did not complete");
    if (w.rc == 0)
        append_fail(fail, sizeof(fail), "expected failure rc != 0");
    if (s1_calls != 0)
        append_fail(fail, sizeof(fail), "expected ZERO libxc calls for S1");
    if (!h_xc_perms_equal(&before_s1, &after_s1))
        append_fail(fail, sizeof(fail), "S1 permissions modified");
    if (!o->empty_stub) {
        if (!num_devs || strcmp(num_devs, "1") != 0 ||
            !dev0 || strcmp(dev0, H_P1_BDF) != 0 ||
            !p1_dom || strcmp(p1_dom, "5") != 0)
            append_fail(fail, sizeof(fail), "P1 backend entry or domid altered");
    }
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static int run_stubdom_guest_assign_fails(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    h_xc_dom_perms before_s1, after_s1, after_h1;
    h_xc_get_dom_perms(H_DOM_S1, &before_s1);

    uint32_t p2_sbdf = h_encode_sbdf(H_P2_DOM, H_P2_BUS, H_P2_DEV, H_P2_FUNC);
    h_xc_set_fail_assign(H_DOM_H1, p2_sbdf, EIO);

    if (h_qmp_server_start(H_DOM_H1, pol_always_ok, NULL) < 0)
        abort();

    libxl_device_pci pci;
    init_pci_p2(&pci);

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    int rc = h_device_pci_add(ctx, H_DOM_H1, &pci, &how);
    libxl_device_pci_dispose(&pci);
    if (rc != 0)
        append_fail(fail, sizeof(fail), "libxl_device_pci_add immediate error");

    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    h_xc_get_dom_perms(H_DOM_S1, &after_s1);
    h_xc_get_dom_perms(H_DOM_H1, &after_h1);
    const h_loop_stats *ls = h_loop_get_stats();

    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY rc %d\n", w.rc);
    printf("KEY s1_perms_match_before %d\n", h_xc_perms_equal(&before_s1, &after_s1) ? 1 : 0);
    h_xc_print_perms("s1_before", H_DOM_S1, &before_s1);
    h_xc_print_perms("s1_after", H_DOM_S1, &after_s1);
    h_xc_print_perms("h1_after_unasserted", H_DOM_H1, &after_h1);
    check_s1_backend_restored(o->empty_stub, fail, sizeof(fail));
    printf("KEY etimes_violations %d\n", ls->etimes_violations);
    h_xc_print_call_log();

    if (done_rc != 0 || idle_rc != 0 || !w.done)
        append_fail(fail, sizeof(fail), "loop did not complete");
    if (w.rc == 0)
        append_fail(fail, sizeof(fail), "expected failure rc != 0");
    if (!h_xc_perms_equal(&before_s1, &after_s1))
        append_fail(fail, sizeof(fail), "S1 leaked P2 permissions after guest xc_assign_device failure");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static h_qmp_action pol_eof_and_always_fail(int conn_index, const char *cmd,
                                            int nth, void *opaque)
{
    eof_policy_cfg *cfg = (eof_policy_cfg *)opaque;
    h_qmp_action a = {
        .reply = (strcmp(cmd, "device_add") == 0) ? H_QMP_REPLY_ERROR : H_QMP_REPLY_OK,
        .error_class = "GenericError",
        .error_desc = "mock",
        .close_after_ms = -1,
        .garbage_after_ms = -1,
    };
    if (strcmp(cmd, "device_add") == 0 && conn_index == 1 && nth == 1)
        a.close_after_ms = cfg->eof_delay_ms;
    return a;
}

static int run_pci_add_device_add_eof_and_fail(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    h_xc_dom_perms before_s1, after_s1;
    h_xc_get_dom_perms(H_DOM_S1, &before_s1);

    eof_policy_cfg cfg = { .eof_delay_ms = o->eof_delay_ms };
    if (h_qmp_server_start(H_DOM_H1, pol_eof_and_always_fail, &cfg) < 0)
        abort();

    libxl_device_pci pci;
    init_pci_p2(&pci);

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    int rc = h_device_pci_add(ctx, H_DOM_H1, &pci, &how);
    libxl_device_pci_dispose(&pci);
    if (rc != 0)
        append_fail(fail, sizeof(fail), "libxl_device_pci_add immediate error");

    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    h_xc_get_dom_perms(H_DOM_S1, &after_s1);
    const h_qmp_stats *qs = h_qmp_get_stats();
    const h_loop_stats *ls = h_loop_get_stats();

    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY rc %d\n", w.rc);
    printf("KEY qmp_accepts %d\n", qs->accepts);
    printf("KEY qmp_device_add_cmds %d\n", qs->device_add_cmds);
    printf("KEY s1_perms_match_before %d\n", h_xc_perms_equal(&before_s1, &after_s1) ? 1 : 0);
    h_xc_print_perms("s1_before", H_DOM_S1, &before_s1);
    h_xc_print_perms("s1_after", H_DOM_S1, &after_s1);
    check_s1_backend_restored(o->empty_stub, fail, sizeof(fail));
    printf("KEY etimes_violations %d\n", ls->etimes_violations);
    printf("KEY elapsed_ms %lld\n", (long long)h_time_elapsed_ms());
    h_xc_print_call_log();
    fflush(stdout);

    if (done_rc != 0 || idle_rc != 0 || !w.done)
        append_fail(fail, sizeof(fail), "loop did not complete/idle");
    if (w.rc == 0)
        append_fail(fail, sizeof(fail), "expected failure rc != 0");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), ls->etimes_first_reason);
    if (!h_xc_perms_equal(&before_s1, &after_s1))
        append_fail(fail, sizeof(fail), "S1 leaked P2 permissions");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static int run_stubdom_leak_multifunction_guest_stage_fails(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    h_xc_dom_perms before_s1, after_s1;
    h_xc_get_dom_perms(H_DOM_S1, &before_s1);

    if (h_qmp_server_start(H_DOM_H1, pol_device_add_always_err, NULL) < 0)
        abort();

    libxl_device_pci pci;
    init_pci_m0_all(&pci);

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    int rc = h_device_pci_add(ctx, H_DOM_H1, &pci, &how);
    libxl_device_pci_dispose(&pci);
    if (rc != 0)
        append_fail(fail, sizeof(fail), "libxl_device_pci_add immediate error");

    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    h_xc_get_dom_perms(H_DOM_S1, &after_s1);
    const h_qmp_stats *qs = h_qmp_get_stats();
    const h_loop_stats *ls = h_loop_get_stats();

    bool be_exists = h_xs_direct_exists(H_S1_BE_PATH);
    const char *num_devs = h_xs_direct_read(H_S1_BE_PATH "/num_devs");
    const char *dev0 = h_xs_direct_read(H_S1_BE_PATH "/dev-0");
    const char *dev1 = h_xs_direct_read(H_S1_BE_PATH "/dev-1");
    const char *p1_dom = h_xs_direct_read("/libxl/pci/" H_P1_XSP "/domid");
    const char *m0_dom = h_xs_direct_read("/libxl/pci/" H_M0_XSP "/domid");
    const char *m1_dom = h_xs_direct_read("/libxl/pci/" H_M1_XSP "/domid");

    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY rc %d\n", w.rc);
    printf("KEY qmp_device_add_cmds %d\n", qs->device_add_cmds);
    printf("KEY s1_perms_match_before %d\n", h_xc_perms_equal(&before_s1, &after_s1) ? 1 : 0);
    h_xc_print_perms("s1_before", H_DOM_S1, &before_s1);
    h_xc_print_perms("s1_after", H_DOM_S1, &after_s1);
    printf("KEY xs_be_exists %d\n", be_exists ? 1 : 0);
    printf("KEY xs_num_devs %s\n", num_devs ? num_devs : "NULL");
    printf("KEY xs_dev0 %s\n", dev0 ? dev0 : "NULL");
    printf("KEY xs_dev1 %s\n", dev1 ? dev1 : "NULL");
    printf("KEY xs_p1_domid %s\n", p1_dom ? p1_dom : "NULL");
    printf("KEY xs_m0_domid %s\n", m0_dom ? m0_dom : "NULL");
    printf("KEY xs_m1_domid %s\n", m1_dom ? m1_dom : "NULL");
    printf("KEY etimes_violations %d\n", ls->etimes_violations);
    printf("KEY elapsed_ms %lld\n", (long long)h_time_elapsed_ms());
    h_xc_print_call_log();

    if (done_rc != 0 || idle_rc != 0 || !w.done)
        append_fail(fail, sizeof(fail), "loop did not complete");
    if (w.rc == 0)
        append_fail(fail, sizeof(fail), "expected failure rc != 0");
    if (!h_xc_perms_equal(&before_s1, &after_s1))
        append_fail(fail, sizeof(fail), "S1 leaked multifunction func-0 permissions");
    if (m0_dom != NULL)
        append_fail(fail, sizeof(fail), "/libxl/pci/0000-05-00-0/domid still present");
    if (o->empty_stub) {
        if (be_exists)
            append_fail(fail, sizeof(fail), "empty-stub PCI backend still exists in xenstore");
    } else {
        if (!num_devs || strcmp(num_devs, "1") != 0)
            append_fail(fail, sizeof(fail), "S1 backend num_devs != 1");
        if (!dev0 || strcmp(dev0, H_P1_BDF) != 0)
            append_fail(fail, sizeof(fail), "S1 backend dev-0 != P1");
        if (dev1 != NULL)
            append_fail(fail, sizeof(fail), "S1 backend dev-1 (0000:05:00.0) still present");
        if (!p1_dom || strcmp(p1_dom, "5") != 0)
            append_fail(fail, sizeof(fail), "P1 /libxl/pci domid altered");
    }
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

static int run_stubdom_add_success_multifunction_regression(const h_opts *o)
{
    xentoollog_logger_stdiostream *lg = NULL;
    libxl_ctx *ctx = setup_common_ctx(o->empty_stub, &lg);
    char fail[512] = "";

    h_xc_dom_perms expected_s1, after_s1, after_h1;
    h_xc_get_dom_perms(H_DOM_S1, &expected_s1);
    h_xc_add_m0_to_perms(&expected_s1);

    if (h_qmp_server_start(H_DOM_H1, pol_always_ok, NULL) < 0)
        abort();

    libxl_device_pci pci;
    init_pci_m0_all(&pci);

    h_ao_waiter w = { 0, 0 };
    libxl_asyncop_how how = { .callback = ao_complete_cb, .u.for_callback = &w };
    int rc = h_device_pci_add(ctx, H_DOM_H1, &pci, &how);
    libxl_device_pci_dispose(&pci);
    if (rc != 0)
        append_fail(fail, sizeof(fail), "libxl_device_pci_add immediate error");

    int done_rc = h_loop_run_until_done(ctx, &w.done, H_MAX_LOOP_STEPS);
    int idle_rc = h_loop_run_until_idle(ctx, H_MAX_LOOP_STEPS);

    h_xc_get_dom_perms(H_DOM_S1, &after_s1);
    h_xc_get_dom_perms(H_DOM_H1, &after_h1);
    uint32_t m0_sbdf = h_encode_sbdf(H_M0_DOM, H_M0_BUS, H_M0_DEV, H_M0_FUNC);
    uint32_t m1_sbdf = h_encode_sbdf(H_M1_DOM, H_M1_BUS, H_M1_DEV, H_M1_FUNC);
    int s1_revokes = h_xc_count_revokes_for_dom(H_DOM_S1);
    int h1_revokes = h_xc_count_revokes_for_dom(H_DOM_H1);
    const h_qmp_stats *qs = h_qmp_get_stats();
    const h_loop_stats *ls = h_loop_get_stats();

    const char *num_devs = h_xs_direct_read(H_S1_BE_PATH "/num_devs");
    const char *dev0 = h_xs_direct_read(H_S1_BE_PATH "/dev-0");
    const char *dev1 = h_xs_direct_read(H_S1_BE_PATH "/dev-1");
    const char *m0_dom = h_xs_direct_read("/libxl/pci/" H_M0_XSP "/domid");
    const char *m1_dom = h_xs_direct_read("/libxl/pci/" H_M1_XSP "/domid");

    printf("KEY ao_done %d\n", (int)w.done);
    printf("KEY rc %d\n", w.rc);
    printf("KEY s1_perms_match_expected %d\n", h_xc_perms_equal(&expected_s1, &after_s1) ? 1 : 0);
    printf("KEY s1_revokes %d\n", s1_revokes);
    printf("KEY h1_revokes %d\n", h1_revokes);
    printf("KEY h1_assigned_m0 %d\n", h_xc_was_assigned(H_DOM_H1, m0_sbdf) ? 1 : 0);
    printf("KEY h1_assigned_m1 %d\n", h_xc_was_assigned(H_DOM_H1, m1_sbdf) ? 1 : 0);
    printf("KEY qmp_device_add_cmds %d\n", qs->device_add_cmds);
    printf("KEY qmp_query_pci_cmds %d\n", qs->query_pci_cmds);
    printf("KEY xs_num_devs %s\n", num_devs ? num_devs : "NULL");
    printf("KEY xs_dev0 %s\n", dev0 ? dev0 : "NULL");
    printf("KEY xs_dev1 %s\n", dev1 ? dev1 : "NULL");
    printf("KEY xs_m0_domid %s\n", m0_dom ? m0_dom : "NULL");
    printf("KEY xs_m1_domid %s\n", m1_dom ? m1_dom : "NULL");
    h_xc_print_perms("s1_after", H_DOM_S1, &after_s1);
    h_xc_print_perms("h1_after", H_DOM_H1, &after_h1);
    printf("KEY etimes_violations %d\n", ls->etimes_violations);
    h_xc_print_call_log();

    if (done_rc != 0 || idle_rc != 0 || !w.done || w.rc != 0)
        append_fail(fail, sizeof(fail), "multifunction pci add did not succeed");
    if (s1_revokes != 0 || h1_revokes != 0)
        append_fail(fail, sizeof(fail), "unexpected revocation call on success");
    if (!h_xc_perms_equal(&expected_s1, &after_s1))
        append_fail(fail, sizeof(fail), "S1 perms do not match expected P1 + func-0");
    if (ls->etimes_violations != 0)
        append_fail(fail, sizeof(fail), "etimes invariant violated");

    teardown_ctx(ctx, lg);
    return report_result(o->label, fail[0] == '\0', fail);
}

int main(int argc, char **argv)
{
    h_loop_install_alarm(30);

    if (argc < 2) {
        fprintf(stderr, "Usage: %s <scenario> [--empty-stub] [--eof-delay-ms N] [--label NAME]\n", argv[0]);
        return 2;
    }

    h_opts o = {
        .scenario = argv[1],
        .label = argv[1],
        .empty_stub = false,
        .eof_delay_ms = 500,
    };

    for (int i = 2; i < argc; i++) {
        if (strcmp(argv[i], "--empty-stub") == 0) {
            o.empty_stub = true;
        } else if (strcmp(argv[i], "--eof-delay-ms") == 0 && i + 1 < argc) {
            o.eof_delay_ms = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--label") == 0 && i + 1 < argc) {
            o.label = argv[++i];
        } else {
            fprintf(stderr, "Unknown option: %s\n", argv[i]);
            return 2;
        }
    }

    if (strcmp(o.scenario, "qmp-once-after-eof") == 0)
        return run_qmp_once_after_eof(&o);
    if (strcmp(o.scenario, "qmp-multi-command-reuse") == 0)
        return run_qmp_multi_command_reuse(&o);
    if (strcmp(o.scenario, "qmp-error-while-pending") == 0)
        return run_qmp_error_while_pending(&o);
    if (strcmp(o.scenario, "qmp-error-reply-then-garbage") == 0)
        return run_qmp_error_reply_then_garbage(&o);
    if (strcmp(o.scenario, "pci-add-device-add-error-then-eof") == 0)
        return run_pci_add_device_add_error_then_eof(&o);
    if (strcmp(o.scenario, "pci-add-device-add-eof-and-fail") == 0)
        return run_pci_add_device_add_eof_and_fail(&o);
    if (strcmp(o.scenario, "stubdom-leak-guest-stage-fails") == 0)
        return run_stubdom_leak_guest_stage_fails(&o);
    if (strcmp(o.scenario, "stubdom-leak-multifunction-guest-stage-fails") == 0)
        return run_stubdom_leak_multifunction_guest_stage_fails(&o);
    if (strcmp(o.scenario, "stubdom-leak-wait-timeout") == 0)
        return run_stubdom_leak_wait_timeout(&o);
    if (strcmp(o.scenario, "stubdom-add-success-regression") == 0)
        return run_stubdom_add_success_regression(&o);
    if (strcmp(o.scenario, "stubdom-add-success-multifunction-regression") == 0)
        return run_stubdom_add_success_multifunction_regression(&o);
    if (strcmp(o.scenario, "stubdom-early-failure-untouched") == 0)
        return run_stubdom_early_failure_untouched(&o);
    if (strcmp(o.scenario, "stubdom-guest-assign-fails") == 0)
        return run_stubdom_guest_assign_fails(&o);

    fprintf(stderr, "Unknown scenario: %s\n", o.scenario);
    return 2;
}
