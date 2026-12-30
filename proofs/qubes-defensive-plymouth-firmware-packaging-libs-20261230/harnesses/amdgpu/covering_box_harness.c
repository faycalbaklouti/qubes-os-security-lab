/* Runs amdgpu_crtc_covering_box() of the patched src/amdgpu_video.c.
 *
 * The functions come from the file as the patches leave it (extracted.c). The
 * types of the X server are the few fields that these functions use, and
 * devPrivate holds a driver CRTC, which is not the RRCrtcPtr that the loop
 * walks over, as in the X server.
 */
#include <stdio.h>
#include <stdlib.h>

typedef int Bool;
#define TRUE 1
#define FALSE 0
#define RR_Rotate_0 1
#define RR_Rotate_90 2
#define RR_Rotate_180 4
#define RR_Rotate_270 8

typedef struct { short x1, y1, x2, y2; } BoxRec, *BoxPtr;
typedef struct { struct { int width, height; } mode; } RRModeRec, *RRModePtr;
typedef struct _xf86Crtc { int enabled; } xf86CrtcRec, *xf86CrtcPtr;
typedef struct _RRCrtc {
        int        x, y, rotation;
        RRModePtr  mode;
        void      *devPrivate;
} RRCrtcRec, *RRCrtcPtr;
typedef struct _RROutput { RRCrtcPtr crtc; } RROutputRec, *RROutputPtr;
typedef struct { int numCrtcs; RRCrtcPtr *crtcs; RROutputPtr first_output; } rrScrPrivRec, *rrScrPrivPtr;
typedef struct { rrScrPrivPtr rr; } ScreenRec, *ScreenPtr;

static int rrPrivKey;
#define dixPrivateKeyRegistered(key) ((void) (key), 1)
#define rrGetScrPriv(screen) ((screen)->rr)
#define RRFirstOutput(screen) ((screen)->rr->first_output)
static Bool amdgpu_crtc_is_enabled (xf86CrtcPtr crtc) { return crtc->enabled; }

#include "extracted.c"

static RRCrtcRec crtcs[2];
static xf86CrtcRec drivers[2];
static RRCrtcPtr crtc_list[2] = { &crtcs[0], &crtcs[1] };
static RRModeRec mode = { { 1920, 1080 } };
static rrScrPrivRec scr_priv = { 2, crtc_list, NULL };
static ScreenRec screen = { &scr_priv };

static int
covering (BoxRec box)
{
        RRCrtcPtr best = amdgpu_crtc_covering_box (&screen, &box, TRUE);
        return best ? (int) (best - crtcs) : -1;
}

int
main (void)
{
        RROutputRec primary;
        BoxRec both = { 0, 0, 100, 100 };
        BoxRec second_only = { 2000, 0, 2100, 100 };

        for (int i = 0; i < 2; i++) {
                crtcs[i].mode = &mode;
                crtcs[i].rotation = RR_Rotate_0;
                crtcs[i].devPrivate = &drivers[i];
                drivers[i].enabled = 1;
        }
        /* two mirrored CRTCs, or the second one next to the first */
        crtcs[0].x = crtcs[1].x = 0;

        printf ("no primary output: crtc %d\n", covering (both));

        scr_priv.first_output = &primary;
        primary.crtc = &crtcs[1];
        printf ("primary output on crtc 1: crtc %d\n", covering (both));

        primary.crtc = &crtcs[0];
        printf ("primary output on crtc 0: crtc %d\n", covering (both));

        crtcs[1].x = 1920;
        primary.crtc = &crtcs[0];
        printf ("box on crtc 1, primary output on crtc 0: crtc %d\n", covering (second_only));

        scr_priv.first_output = NULL;
        printf ("box on no crtc: crtc %d\n", covering ((BoxRec) { 5000, 0, 5100, 100 }));
        return 0;
}
