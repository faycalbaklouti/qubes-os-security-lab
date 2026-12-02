#include <assert.h>
#include <limits.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum usbip_side { USBIP_VHCI, USBIP_STUB, USBIP_VUDC };

struct usb_iso_packet_descriptor {
    uint32_t offset;
    uint32_t length;
    uint32_t actual_length;
    int32_t status;
};

struct usbip_iso_packet_descriptor {
    uint32_t offset;
    uint32_t length;
    uint32_t actual_length;
    uint32_t status;
};

struct urb {
    bool is_iso;
    bool is_in;
    uint8_t *transfer_buffer;
    uint32_t transfer_buffer_length;
    uint32_t actual_length;
    int number_of_packets;
    struct usb_iso_packet_descriptor iso_frame_desc[4];
};

static int model_usbip_recv_xbuff(enum usbip_side side, struct urb *urb,
                                  const uint8_t *wire, size_t wire_len)
{
    int size;
#ifndef FIXED
    if (side == USBIP_STUB || side == USBIP_VUDC) {
        if (urb->is_in)
            return 0;
        size = (int)urb->transfer_buffer_length;
    } else {
        if (!urb->is_in)
            return 0;
        size = (int)urb->actual_length;
    }
    if (!(size > 0))
        return 0;
    if ((uint32_t)size > urb->transfer_buffer_length)
        return -32; /* -EPIPE */
#else
    if (side == USBIP_STUB || side == USBIP_VUDC) {
        if (urb->is_in)
            return 0;
        if (urb->transfer_buffer_length > (uint32_t)INT_MAX)
            return -32;
        size = (int)urb->transfer_buffer_length;
    } else {
        if (urb->actual_length > urb->transfer_buffer_length ||
            urb->actual_length > (uint32_t)INT_MAX)
            return -32;
        if (!urb->is_in)
            return 0;
        size = (int)urb->actual_length;
    }
    if (size == 0)
        return 0;
#endif
    if ((size_t)size > wire_len)
        return -32;
    memcpy(urb->transfer_buffer, wire, (size_t)size);
    return size;
}

static int model_usbip_recv_iso(enum usbip_side side, struct urb *urb,
                                const struct usbip_iso_packet_descriptor *wire_iso)
{
    int np = urb->number_of_packets;
    if (!urb->is_iso || np == 0)
        return 0;
#ifndef FIXED
    (void)side;
    int total_length = 0;
    for (int i = 0; i < np; i++) {
        urb->iso_frame_desc[i].offset = wire_iso[i].offset;
        urb->iso_frame_desc[i].length = wire_iso[i].length;
        urb->iso_frame_desc[i].status = (int32_t)wire_iso[i].status;
        urb->iso_frame_desc[i].actual_length = wire_iso[i].actual_length;
        total_length += (int)urb->iso_frame_desc[i].actual_length;
    }
    if ((uint32_t)total_length != urb->actual_length)
        return -32;
    return np * (int)sizeof(*wire_iso);
#else
    uint64_t total_length = 0;
    for (int i = 0; i < np; i++) {
        uint32_t off, len, act;
        if (side == USBIP_VHCI) {
            off = urb->iso_frame_desc[i].offset;
            len = urb->iso_frame_desc[i].length;
            act = wire_iso[i].actual_length;
            if (wire_iso[i].offset != off || wire_iso[i].length != len ||
                act > len || off > urb->transfer_buffer_length ||
                act > urb->transfer_buffer_length - off)
                return -32;
        } else {
            off = wire_iso[i].offset;
            len = wire_iso[i].length;
            act = wire_iso[i].actual_length;
            if (off > urb->transfer_buffer_length ||
                len > urb->transfer_buffer_length - off ||
                act > len)
                return -32;
        }
        total_length += act;
    }
    if (total_length != urb->actual_length)
        return -32;
    for (int i = 0; i < np; i++) {
        if (side == USBIP_VHCI) {
            urb->iso_frame_desc[i].status = (int32_t)wire_iso[i].status;
            urb->iso_frame_desc[i].actual_length = wire_iso[i].actual_length;
        } else {
            urb->iso_frame_desc[i].offset = wire_iso[i].offset;
            urb->iso_frame_desc[i].length = wire_iso[i].length;
            urb->iso_frame_desc[i].status = (int32_t)wire_iso[i].status;
            urb->iso_frame_desc[i].actual_length = wire_iso[i].actual_length;
        }
    }
    return np * (int)sizeof(*wire_iso);
#endif
}

static void model_usbip_pad_iso(struct urb *urb)
{
    int np = urb->number_of_packets;
    if (!urb->is_iso)
        return;
#ifndef FIXED
    int actualoffset = (int)urb->actual_length;
    if (np == 0 || urb->actual_length == 0)
        return;
    if (urb->actual_length == urb->transfer_buffer_length)
        return;
    for (int i = np - 1; i > 0; i--) {
        actualoffset -= (int)urb->iso_frame_desc[i].actual_length;
        memmove(urb->transfer_buffer + urb->iso_frame_desc[i].offset,
                urb->transfer_buffer + actualoffset,
                urb->iso_frame_desc[i].actual_length);
    }
#else
    uint32_t actualoffset = urb->actual_length;
    if (np <= 0 || urb->actual_length == 0 || !urb->transfer_buffer)
        return;
    if (urb->actual_length > urb->transfer_buffer_length)
        return;
    if (urb->actual_length == urb->transfer_buffer_length)
        return;
    for (int i = np - 1; i > 0; i--) {
        uint32_t len = urb->iso_frame_desc[i].actual_length;
        uint32_t off = urb->iso_frame_desc[i].offset;
        if (len > actualoffset || off > urb->transfer_buffer_length ||
            len > urb->transfer_buffer_length - off)
            return;
        actualoffset -= len;
        memmove(urb->transfer_buffer + off,
                urb->transfer_buffer + actualoffset, len);
    }
#endif
}

int main(int argc, char **argv)
{
    const char *mode = (argc > 1) ? argv[1] : "all";

    if (strcmp(mode, "iso_oob") == 0 || strcmp(mode, "all") == 0) {
        struct urb urb = {
            .is_iso = true, .is_in = true,
            .transfer_buffer = calloc(1, 256),
            .transfer_buffer_length = 256,
            .actual_length = 64,
            .number_of_packets = 2,
            .iso_frame_desc = {
                { .offset = 0, .length = 128 },
                { .offset = 128, .length = 128 },
            },
        };
        uint8_t payload[64];
        memset(payload, 0x41, sizeof(payload));
        struct usbip_iso_packet_descriptor bad_iso[2] = {
            { .offset = 0, .length = 128, .actual_length = 0, .status = 0 },
            { .offset = 512, .length = 128, .actual_length = 64, .status = 0 },
        };
        assert(model_usbip_recv_xbuff(USBIP_VHCI, &urb, payload, sizeof(payload)) == 64);
        int rc = model_usbip_recv_iso(USBIP_VHCI, &urb, bad_iso);
#ifdef FIXED
        assert(rc == -32);
        assert(urb.iso_frame_desc[1].offset == 128);
        printf("[FIXED] iso_oob rejected cleanly (rc=%d)\n", rc);
#else
        assert(rc > 0);
        model_usbip_pad_iso(&urb); /* Triggers ASan heap-buffer-overflow WRITE */
#endif
        free(urb.transfer_buffer);
    }

    if (strcmp(mode, "iso_wrap") == 0 || strcmp(mode, "all") == 0) {
        struct urb urb = {
            .is_iso = true, .is_in = true,
            .transfer_buffer = calloc(1, 256),
            .transfer_buffer_length = 256,
            .actual_length = 1,
            .number_of_packets = 2,
            .iso_frame_desc = {
                { .offset = 0, .length = 128 },
                { .offset = 128, .length = 128 },
            },
        };
        struct usbip_iso_packet_descriptor wrap_iso[2] = {
            { .offset = 0, .length = 128, .actual_length = 0x80000001u, .status = 0 },
            { .offset = 128, .length = 128, .actual_length = 0x80000000u, .status = 0 },
        };
        int rc = model_usbip_recv_iso(USBIP_VHCI, &urb, wrap_iso);
#ifdef FIXED
        assert(rc == -32);
        printf("[FIXED] iso_wrap rejected cleanly (rc=%d)\n", rc);
#else
        assert(rc > 0);
        model_usbip_pad_iso(&urb); /* Triggers UBSan/ASan negative offset OOB */
#endif
        free(urb.transfer_buffer);
    }

    if (strcmp(mode, "xbuff_sign") == 0 || strcmp(mode, "all") == 0) {
        struct urb urb_in = {
            .is_iso = false, .is_in = true,
            .transfer_buffer = calloc(1, 64),
            .transfer_buffer_length = 64,
            .actual_length = 0xFFFFFFFFu, /* -1 signed wire value */
        };
        struct urb urb_out = {
            .is_iso = false, .is_in = false,
            .transfer_buffer = calloc(1, 64),
            .transfer_buffer_length = 64,
            .actual_length = 0x7FFFFFFFu,
        };
        uint8_t wire[64] = {0};
        int rc_in = model_usbip_recv_xbuff(USBIP_VHCI, &urb_in, wire, sizeof(wire));
        int rc_out = model_usbip_recv_xbuff(USBIP_VHCI, &urb_out, wire, sizeof(wire));
#ifdef FIXED
        assert(rc_in == -32 && rc_out == -32);
        printf("[FIXED] xbuff_sign rejected negative IN (rc=%d) and oversized OUT (rc=%d)\n",
               rc_in, rc_out);
#else
        printf("[PRE-FIX BUG] xbuff_sign ACCEPTED actual_length=0x%x on IN (rc=%d) and 0x%x on OUT (rc=%d)!\n",
               urb_in.actual_length, rc_in, urb_out.actual_length, rc_out);
        assert(rc_in == 0 && rc_out == 0);
#endif
        free(urb_in.transfer_buffer);
        free(urb_out.transfer_buffer);
    }

    if (strcmp(mode, "valid") == 0 || strcmp(mode, "all") == 0) {
        struct urb urb = {
            .is_iso = true, .is_in = true,
            .transfer_buffer = calloc(1, 256),
            .transfer_buffer_length = 256,
            .actual_length = 32,
            .number_of_packets = 2,
            .iso_frame_desc = {
                { .offset = 0, .length = 128 },
                { .offset = 128, .length = 128 },
            },
        };
        uint8_t payload[32];
        memset(payload, 0x11, 16);
        memset(payload + 16, 0x22, 16);
        struct usbip_iso_packet_descriptor ok_iso[2] = {
            { .offset = 0, .length = 128, .actual_length = 16, .status = 0 },
            { .offset = 128, .length = 128, .actual_length = 16, .status = 0 },
        };
        assert(model_usbip_recv_xbuff(USBIP_VHCI, &urb, payload, sizeof(payload)) == 32);
        assert(model_usbip_recv_iso(USBIP_VHCI, &urb, ok_iso) == 32);
        model_usbip_pad_iso(&urb);
        assert(urb.transfer_buffer[0] == 0x11 && urb.transfer_buffer[128] == 0x22);
        printf("[VALID] legitimate ISO transfer unpacked cleanly\n");
        free(urb.transfer_buffer);
    }
    return 0;
}
