/*
 * Source-bound test for VchanSendMessage() of qubes-gui-agent-windows (gui-agent/vchan.c), cut out of the file at
 * the base commit and at the patched commit (SRC_INC).
 *
 * The model of VchanSendBuffer() returns FALSE for the call whose number is in g_fail_call, as the function of
 * windows-utils does when the vchan is closed, and counts the calls.
 *
 * Run:  ./h_gui_send CASE      (one case per process)
 */
#include "winshim.h"

struct msg_hdr
{
    uint32_t type;
    uint32_t window;
    uint32_t untrusted_len;
};

static void *g_Vchan;
static int g_calls, g_fail_call;

static BOOL VchanSendBuffer(void *vchan, const void *data, size_t size, const WCHAR *what)
{
    (void)vchan; (void)data; (void)size; (void)what;
    return ++g_calls != g_fail_call;
}

#include SRC_INC

static BOOL send_message(void)
{
    struct msg_hdr header = { 1, 2, 4 };
    int body = 5;

    return VchanSendMessage(&header, sizeof(header), &body, sizeof(body), L"test");
}

static int case_header_send_fails(void)
{
    g_fail_call = 1;

    CHECK(send_message() == FALSE, "a failed send of the header is reported");
    CHECK(g_calls == 1, "the body is not sent after a failed header");
    return harness_finish();
}

static int case_body_send_fails(void)
{
    g_fail_call = 2;

    CHECK(send_message() == FALSE, "a failed send of the body is reported");
    CHECK(g_calls == 2, "header and body were tried");
    return harness_finish();
}

static int case_both_sent(void)
{
    CHECK(send_message() == TRUE, "a message that was sent is reported as sent");
    CHECK(g_calls == 2, "header and body are sent");
    return harness_finish();
}

static const struct harness_case cases[] = {
    { "header_send_fails", case_header_send_fails },
    { "body_send_fails", case_body_send_fails },
    { "both_sent", case_both_sent },
};

HARNESS_MAIN(cases)
