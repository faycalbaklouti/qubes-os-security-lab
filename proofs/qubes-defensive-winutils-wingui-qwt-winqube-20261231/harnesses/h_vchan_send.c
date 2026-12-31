/*
 * Source-bound test for VchanSendBuffer() of qubes-windows-utils (src/vchan-common.c), cut out of the file at the
 * base commit and at the patched commit (SRC_INC).
 *
 * The model is a ring of 64 bytes with a peer that reads a number of bytes at every Sleep() and that can close
 * the vchan after a number of sleeps. It follows libxenvchan (qubes-vmm-xen-windows-pvdrivers, src/libxenvchan):
 * libvchan_send() fails if the vchan is closed or if the data is larger than the ring, and it blocks until all of
 * the data fits. A call that would block is a mistake of the caller, so the model stops the case.
 * Sleep() stops a loop that waits for ever.
 *
 * Run:  ./h_vchan_send CASE      (one case per process)
 */
#include "winshim.h"

#define RING_SIZE 64

struct libvchan
{
    int used;
    int open;
};
typedef struct libvchan libvchan_t;

static unsigned char g_sent[1024];
static int g_sent_size, g_send_calls, g_max_chunk;
static int g_sleeps, g_drain_per_sleep, g_close_after_sleeps;
static jmp_buf g_stop_jmp;
static int g_would_block;

static int libvchan_buffer_space(libvchan_t *vchan)
{
    return RING_SIZE - vchan->used;
}

static VARIANT_SHIM int libvchan_is_open(libvchan_t *vchan)
{
    return vchan->open ? 1 : 0;
}

static int libvchan_send(libvchan_t *vchan, const void *data, size_t size)
{
    if (!vchan->open || size > RING_SIZE)
        return -1;
    if ((int)size > libvchan_buffer_space(vchan))
    {
        g_would_block = 1;
        longjmp(g_stop_jmp, 2);
    }
    memcpy(g_sent + g_sent_size, data, size);
    g_sent_size += (int)size;
    vchan->used += (int)size;
    g_send_calls++;
    if ((int)size > g_max_chunk)
        g_max_chunk = (int)size;
    return (int)size;
}

static libvchan_t *g_vchan;

static void Sleep(DWORD milliseconds)
{
    (void)milliseconds;
    if (++g_sleeps > 1000)
        longjmp(g_stop_jmp, 1);
    if (g_vchan->open)
    {
        g_vchan->used -= g_drain_per_sleep < g_vchan->used ? g_drain_per_sleep : g_vchan->used;
        if (g_close_after_sleeps && g_sleeps >= g_close_after_sleeps)
            g_vchan->open = 0;
    }
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static unsigned char g_message[256];

/* returns 1 if the call ended and 0 if the loop of the caller never ended */
static int send_message(libvchan_t *vchan, size_t size, volatile int *result)
{
    volatile int ended = 0;

    for (size_t i = 0; i < sizeof(g_message); i++)
        g_message[i] = (unsigned char)(i * 7 + 1);
    g_vchan = vchan;
    if (setjmp(g_stop_jmp) == 0)
    {
        *result = VchanSendBuffer(vchan, g_message, size, L"test");
        ended = 1;
    }
    return ended;
}

static int case_fits_at_once(void)
{
    libvchan_t vchan = { 0, 1 };
    volatile int result = -1;

    CHECK(send_message(&vchan, 40, &result), "the call returns");
    CHECK(result == TRUE, "the buffer is sent");
    CHECK(g_send_calls == 1 && g_sleeps == 0, "one libvchan_send() call, no waiting");
    CHECK(g_sent_size == 40 && memcmp(g_sent, g_message, 40) == 0, "the peer gets the bytes of the buffer");
    return harness_finish();
}

static int case_exact_ring_size(void)
{
    libvchan_t vchan = { 0, 1 };
    volatile int result = -1;

    CHECK(send_message(&vchan, RING_SIZE, &result), "the call returns");
    CHECK(result == TRUE, "a buffer as large as the ring is sent");
    CHECK(g_send_calls == 1 && g_sent_size == RING_SIZE, "in one libvchan_send() call");
    return harness_finish();
}

static int case_waits_for_space(void)
{
    libvchan_t vchan = { 50, 1 };
    volatile int result = -1;

    g_drain_per_sleep = 10;
    CHECK(send_message(&vchan, 30, &result), "the call returns");
    CHECK(result == TRUE, "the buffer is sent once the peer has read");
    CHECK(g_sent_size == 30 && memcmp(g_sent, g_message, 30) == 0, "the peer gets the bytes in order");
    CHECK(!g_would_block, "libvchan_send() is never called with more data than there is space for");
    return harness_finish();
}

static int case_larger_than_ring(void)
{
    libvchan_t vchan = { 0, 1 };
    volatile int result = -1;

    g_drain_per_sleep = RING_SIZE;
    CHECK(send_message(&vchan, 200, &result), "a buffer larger than the ring does not hang the caller");
    CHECK(result == TRUE, "the buffer is sent");
    CHECK(g_sent_size == 200 && memcmp(g_sent, g_message, 200) == 0, "the peer gets the bytes in order");
    CHECK(g_max_chunk <= RING_SIZE, "no piece is larger than the ring");
    return harness_finish();
}

static int case_peer_closes_while_full(void)
{
    libvchan_t vchan = { RING_SIZE, 1 };
    volatile int result = -1;

    g_close_after_sleeps = 3;
    CHECK(send_message(&vchan, 10, &result), "the call returns after the peer has closed the vchan");
    CHECK(result == FALSE, "the send fails");
    CHECK(g_sent_size == 0, "nothing was sent");
    return harness_finish();
}

static int case_closed_vchan(void)
{
    libvchan_t vchan = { 0, 0 };
    volatile int result = -1;

    CHECK(send_message(&vchan, 10, &result), "the call returns");
    CHECK(result == FALSE, "the send fails");
    CHECK(g_sent_size == 0, "nothing was sent");
    return harness_finish();
}

static int case_zero_size_open(void)
{
    libvchan_t vchan = { 0, 1 };
    volatile int result = -1;

    CHECK(send_message(&vchan, 0, &result), "the call returns");
    CHECK(result == TRUE, "a send of 0 bytes on an open vchan succeeds");
    CHECK(g_sent_size == 0, "nothing is sent");
    return harness_finish();
}

static int case_zero_size_closed_vchan(void)
{
    libvchan_t vchan = { 0, 0 };
    volatile int result = -1;

    CHECK(send_message(&vchan, 0, &result), "the call returns");
    CHECK(result == FALSE, "a send of 0 bytes on a closed vchan still fails, as it did with libvchan_send()");
    return harness_finish();
}

static const struct harness_case cases[] = {
    { "fits_at_once", case_fits_at_once },
    { "exact_ring_size", case_exact_ring_size },
    { "waits_for_space", case_waits_for_space },
    { "larger_than_ring", case_larger_than_ring },
    { "peer_closes_while_full", case_peer_closes_while_full },
    { "closed_vchan", case_closed_vchan },
    { "zero_size_open", case_zero_size_open },
    { "zero_size_closed_vchan", case_zero_size_closed_vchan },
};

HARNESS_MAIN(cases)
