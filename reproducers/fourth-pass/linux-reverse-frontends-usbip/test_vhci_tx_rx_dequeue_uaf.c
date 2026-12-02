#include <assert.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct urb {
    void *hcpriv;
    uint8_t *transfer_buffer;
    uint32_t transfer_buffer_length;
    uint32_t transfer_flags;
    int portnum;
};

struct vhci_device;

struct vhci_priv {
    uint32_t seqnum;
    struct vhci_device *vdev;
    struct urb *urb;
    struct vhci_priv *next;
};

struct vhci_unlink {
    uint32_t seqnum;
    uint32_t unlink_seqnum;
    struct vhci_unlink *next;
};

struct vhci_device {
    pthread_mutex_t priv_lock;
    pthread_cond_t tx_done_cond;
    struct vhci_priv *priv_tx;
    struct vhci_priv *priv_rx;
    struct vhci_priv *tx_priv;
    struct vhci_unlink *unlink_tx;
    struct vhci_unlink *unlink_rx;
    bool tcp_connected;
};

static struct urb *pickup_urb_and_free_priv_locked(struct vhci_device *vdev, uint32_t seqnum)
{
    struct vhci_priv **pp = &vdev->priv_rx;
    while (*pp) {
        struct vhci_priv *priv = *pp;
        if (priv->seqnum == seqnum) {
            struct urb *urb = priv->urb;
            *pp = priv->next;
            free(priv);
            urb->hcpriv = NULL;
            return urb;
        }
        pp = &priv->next;
    }
    return NULL;
}

static void giveback_and_free_urb(struct urb *urb)
{
    free(urb->transfer_buffer);
    free(urb);
}

/* Case 2a: vhci_tx dequeues priv -> interleaved vhci_rx RET_SUBMIT -> vhci_tx uses urb/buffer */
static void test_tx_rx_submit_uaf(void)
{
    struct vhci_device vdev = { .tcp_connected = true };
    pthread_mutex_init(&vdev.priv_lock, NULL);
    pthread_cond_init(&vdev.tx_done_cond, NULL);

    struct urb *urb = calloc(1, sizeof(*urb));
    urb->transfer_buffer = malloc(64);
    memset(urb->transfer_buffer, 0x5A, 64);
    urb->transfer_buffer_length = 64;
    urb->portnum = 1;

    struct vhci_priv *priv = calloc(1, sizeof(*priv));
    priv->seqnum = 1;
    priv->vdev = &vdev;
    priv->urb = urb;
    urb->hcpriv = priv;
    vdev.priv_tx = priv;

    /* Step 1: vhci_tx dequeues from priv_tx */
    pthread_mutex_lock(&vdev.priv_lock);
    struct vhci_priv *txp = vdev.priv_tx;
    vdev.priv_tx = txp->next;
    txp->next = NULL;
#ifndef FIXED
    txp->next = vdev.priv_rx;
    vdev.priv_rx = txp; /* BUG: visible to vhci_rx BEFORE send completes! */
#else
    vdev.tx_priv = txp; /* FIXED: held off priv_rx until send completes */
#endif
    pthread_mutex_unlock(&vdev.priv_lock);

    /* Step 2: Interleaved premature USBIP_RET_SUBMIT(seqnum=1) on vhci_rx */
    pthread_mutex_lock(&vdev.priv_lock);
#ifndef FIXED
    struct urb *rx_urb = pickup_urb_and_free_priv_locked(&vdev, 1);
    pthread_mutex_unlock(&vdev.priv_lock);
    assert(rx_urb != NULL);
    giveback_and_free_urb(rx_urb); /* Frees priv, urb, transfer_buffer! */
#else
    /* With tx_priv set, priv is NOT on priv_rx yet; vhci_rx waits for tx_done */
    assert(vdev.tx_priv == txp);
    assert(pickup_urb_and_free_priv_locked(&vdev, 1) == NULL);
    pthread_mutex_unlock(&vdev.priv_lock);
#endif

    /* Step 3: vhci_tx continues setting up PDU & sending urb->transfer_buffer */
    uint8_t wire_out[64];
    struct urb *tx_urb = txp->urb;          /* PRE-FIX: ASan heap-use-after-free on priv */
    tx_urb->transfer_flags |= 0x40000u;     /* PRE-FIX: ASan UAF WRITE on urb */
    memcpy(wire_out, tx_urb->transfer_buffer, 64); /* PRE-FIX: ASan UAF READ -> info leak */
    assert(wire_out[0] == 0x5A);

#ifdef FIXED
    /* Step 4: vhci_tx finishes send -> moves priv to priv_rx */
    pthread_mutex_lock(&vdev.priv_lock);
    vdev.tx_priv = NULL;
    txp->next = vdev.priv_rx;
    vdev.priv_rx = txp;
    /* Now vhci_rx wakes up and completes cleanly */
    struct urb *rx_urb = pickup_urb_and_free_priv_locked(&vdev, 1);
    pthread_mutex_unlock(&vdev.priv_lock);
    assert(rx_urb == tx_urb);
    giveback_and_free_urb(rx_urb);
    printf("[FIXED] vhci_tx/vhci_rx submit lifecycle serialized cleanly (no UAF)\n");
#endif
}

/* Case 2b: vhci_send_cmd_unlink vs vhci_recv_ret_unlink */
static void test_tx_rx_unlink_uaf(void)
{
    struct vhci_device vdev = { .tcp_connected = true };
    pthread_mutex_init(&vdev.priv_lock, NULL);

    struct vhci_unlink *u = calloc(1, sizeof(*u));
    u->seqnum = 2;
    u->unlink_seqnum = 1;
    vdev.unlink_tx = u;

    pthread_mutex_lock(&vdev.priv_lock);
    struct vhci_unlink *cur = vdev.unlink_tx;
    vdev.unlink_tx = cur->next;
#ifdef FIXED
    uint32_t seqnum = cur->seqnum;
    uint32_t unlink_seqnum = cur->unlink_seqnum;
#endif
    cur->next = vdev.unlink_rx;
    vdev.unlink_rx = cur;
    pthread_mutex_unlock(&vdev.priv_lock);

    /* Interleaved vhci_recv_ret_unlink frees cur */
    pthread_mutex_lock(&vdev.priv_lock);
    struct vhci_unlink *found = vdev.unlink_rx;
    vdev.unlink_rx = found->next;
    pthread_mutex_unlock(&vdev.priv_lock);
    free(found);

#ifndef FIXED
    /* PRE-FIX: ASan heap-use-after-free reading cur->seqnum / cur->unlink_seqnum */
    uint32_t seqnum = cur->seqnum;
    uint32_t unlink_seqnum = cur->unlink_seqnum;
#endif
    assert(seqnum == 2 && unlink_seqnum == 1);
#ifdef FIXED
    printf("[FIXED] vhci_send_cmd_unlink copied fields under priv_lock cleanly\n");
#endif
}

/* Case 2c: vhci_urb_dequeue vs vhci_rx lock-domain mismatch */
static void test_dequeue_rx_uaf(void)
{
    struct vhci_device vdev = { .tcp_connected = false };
    pthread_mutex_init(&vdev.priv_lock, NULL);

    struct urb *urb = calloc(1, sizeof(*urb));
    urb->portnum = 1;
    struct vhci_priv *priv = calloc(1, sizeof(*priv));
    priv->seqnum = 3;
    priv->vdev = &vdev;
    priv->urb = urb;
    urb->hcpriv = priv;
    vdev.priv_rx = priv;

#ifndef FIXED
    /* vhci_urb_dequeue reads priv WITHOUT priv_lock */
    struct vhci_priv *p = urb->hcpriv;
    /* Concurrent vhci_rx frees priv under priv_lock */
    pthread_mutex_lock(&vdev.priv_lock);
    struct urb *u = pickup_urb_and_free_priv_locked(&vdev, 3);
    pthread_mutex_unlock(&vdev.priv_lock);
    assert(u == urb);
    /* vhci_urb_dequeue now dereferences freed p->vdev and double-frees p! */
    struct vhci_device *d = p->vdev; /* ASan heap-use-after-free */
    (void)d;
    free(p); /* ASan double-free */
#else
    /* FIXED: acquire vdev->priv_lock via portnum BEFORE reading urb->hcpriv */
    pthread_mutex_lock(&vdev.priv_lock);
    struct urb *u = pickup_urb_and_free_priv_locked(&vdev, 3);
    pthread_mutex_unlock(&vdev.priv_lock);
    assert(u == urb);

    pthread_mutex_lock(&vdev.priv_lock);
    struct vhci_priv *p = urb->hcpriv;
    assert(p == NULL);
    pthread_mutex_unlock(&vdev.priv_lock);
    printf("[FIXED] vhci_urb_dequeue safely observed urb->hcpriv == NULL under priv_lock\n");
#endif
    free(urb);
}

int main(int argc, char **argv)
{
    const char *mode = (argc > 1) ? argv[1] : "all";
    if (strcmp(mode, "submit") == 0 || strcmp(mode, "all") == 0)
        test_tx_rx_submit_uaf();
    if (strcmp(mode, "unlink") == 0 || strcmp(mode, "all") == 0)
        test_tx_rx_unlink_uaf();
    if (strcmp(mode, "dequeue") == 0 || strcmp(mode, "all") == 0)
        test_dequeue_rx_uaf();
    return 0;
}
