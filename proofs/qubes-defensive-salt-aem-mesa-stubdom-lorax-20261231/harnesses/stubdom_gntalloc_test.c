/* Runs the real extras/mini-os/gntalloc.c added by the qubes patch against
 * stand-ins for the Mini-OS grant table and event channel calls. */
#include <errno.h>
#include <malloc.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "mini-os/gntalloc.h"

#define UNUSED __attribute__((unused))

static int notified;
static int busy_refs;
static grant_ref_t next_ref = 8;

grant_ref_t
gnttab_grant_access(domid_t domid UNUSED, unsigned long frame UNUSED, int readonly UNUSED)
{
   return next_ref++;
}

int
gnttab_end_access(grant_ref_t ref)
{
   if (ref == (grant_ref_t)-1) {
      printf("BUG: gnttab_end_access(%u) on an invalid reference\n", ref);
      exit(3);
   }
   if (busy_refs > 0) {
      busy_refs--;
      return 0;
   }
   return 1;
}

int
notify_remote_via_evtchn(evtchn_port_t port UNUSED)
{
   notified++;
   return 0;
}

int
main(int argc, char **argv)
{
   struct gntalloc alloc;
   uint32_t refs[4];
   const char *s = argc > 1 ? argv[1] : "";

   gntalloc_init(&alloc);

   if (!strcmp(s, "page-count-overflows")) {
      const int count = 0x100001;
      uint32_t *many = malloc(count * sizeof(*many));
      void *area = gntalloc_share_pages(&alloc, 1, count, many, 1, -1, -1);
      int rc = area && malloc_usable_size(area) < (size_t)count * 4096 ? 1 : 0;
      printf("share_pages(count=%d)=%s%s\n", count, area ? "area" : "NULL",
             rc ? ", smaller than the shared pages" : "");
      if (area)
         gntalloc_munmap(&alloc, area, count);
      free(many);
      return rc;
   }
   if (!strcmp(s, "page-count-zero")) {
      void *area = gntalloc_share_pages(&alloc, 1, 0, refs, 1, -1, -1);
      printf("share_pages(count=0)=%s\n", area ? "area" : "NULL");
      if (area)
         gntalloc_munmap(&alloc, area, 0);
      return area ? 1 : 0;
   }
   if (!strcmp(s, "notify-offset-outside-pages")) {
      void *area = gntalloc_share_pages(&alloc, 1, 1, refs, 1, 0x2000, -1);
      printf("share_pages(notify_offset=0x2000)=%s\n", area ? "area" : "NULL");
      if (area)
         gntalloc_munmap(&alloc, area, 1);
      return area ? 1 : 0;
   }
   if (!strcmp(s, "notify-offset-inside-pages")) {
      void *area = gntalloc_share_pages(&alloc, 1, 2, refs, 1, 5000, 7);
      if (!area)
         return 1;
      ((uint8_t *)area)[5000] = 0xff;
      int ret = gntalloc_munmap(&alloc, area, 2);
      printf("munmap=%d notified=%d\n", ret, notified);
      return ret == 0 && notified == 1 ? 0 : 1;
   }
   if (!strcmp(s, "unmap-retry-after-busy-grant")) {
      void *area = gntalloc_share_pages(&alloc, 1, 3, refs, 1, -1, -1);
      if (!area)
         return 1;
      busy_refs = 1;
      gntalloc_munmap(&alloc, area, 3);
      printf("first munmap: one grant was busy\n");
      busy_refs = 0;
      gntalloc_fini(&alloc);
      printf("fini done, list %s\n", LIST_EMPTY(&alloc.gref_list) ? "empty" : "not empty");
      return LIST_EMPTY(&alloc.gref_list) ? 0 : 1;
   }
   return 2;
}
