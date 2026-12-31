/*
 * Calls the real libxenvchan_write() of the Windows PV drivers on a fake ring
 * and makes the event channel notification fail. The call must return -1
 * after one failed notification. Without the fix, the position in the buffer
 * goes backwards, and the function keeps sending.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "libxenvchan.h"

#define RING_ORDER 10
#define MAX_NOTIFY_CALLS 3

static unsigned notify_calls;
static struct vchan_interface *ring;
static uint8_t *ring_data;
static uint8_t *storage;

static void finish(int status)
{
    free(ring);
    free(ring_data);
    free(storage);
    exit(status);
}

DWORD XcEvtchnNotify(PXENCONTROL_CONTEXT xc, ULONG port)
{
    (void)xc;
    (void)port;
    if (++notify_calls >= MAX_NOTIFY_CALLS) {
        printf("FAIL: libxenvchan_write kept sending after a notify error (%u calls)\n",
               notify_calls);
        finish(1);
    }
    return 1;
}

DWORD WaitForSingleObject(HANDLE handle, DWORD milliseconds)
{
    (void)handle;
    (void)milliseconds;
    return WAIT_OBJECT_0;
}

DWORD XcGnttabUnmapForeignPages(PXENCONTROL_CONTEXT xc, void *address)
{
    (void)xc;
    (void)address;
    return 0;
}

DWORD XcEvtchnClose(PXENCONTROL_CONTEXT xc, ULONG port)
{
    (void)xc;
    (void)port;
    return 0;
}

void XcClose(PXENCONTROL_CONTEXT xc)
{
    (void)xc;
}

DWORD XcGnttabRevokeForeignAccess(PXENCONTROL_CONTEXT xc, void *address)
{
    (void)xc;
    (void)address;
    return 0;
}

int main(void)
{
    struct libxenvchan ctrl;
    int ret;

    setvbuf(stdout, NULL, _IONBF, 0);
    ring = calloc(1, sizeof(*ring));
    ring_data = calloc(1, 1 << RING_ORDER);
    storage = calloc(1, 64);
    if (!ring || !ring_data || !storage)
        finish(2);

    memset(&ctrl, 0, sizeof(ctrl));
    ctrl.ring = ring;
    ctrl.is_server = 1;
    ctrl.server_persist = 1;
    ctrl.blocking = 1;
    ctrl.write.shr = &ring->right;
    ctrl.write.buffer = ring_data;
    ctrl.write.order = RING_ORDER;
    ctrl.read.shr = &ring->left;
    ctrl.read.order = RING_ORDER;
    /* the peer asked to be told about new data */
    ring->srv_notify = VCHAN_NOTIFY_WRITE;

    /* one byte of slack in front of the data, so an index error is not a crash */
    ret = libxenvchan_write(&ctrl, storage + 8, 16);
    if (ret != -1) {
        printf("FAIL: libxenvchan_write returned %d, expected -1\n", ret);
        finish(1);
    }
    printf("ok: libxenvchan_write returned -1 after %u failed notification\n",
           notify_calls);
    finish(0);
    return 0;
}
