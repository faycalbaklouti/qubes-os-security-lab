
/*
 * E2E TEST HOOK (not part of the patch under test).  If the Xen command
 * line contains "e2e_fail_alloc=N", the Nth allocation made by this file
 * returns NULL with GRUB_ERR_OUT_OF_MEMORY.  Every allocation is logged
 * with its source line so the failing site is visible on the console.
 */
static int e2e_fail_at = -1, e2e_alloc_no;

static void
e2e_hook_init (void)
{
  const char *c = grub_strstr ((const char *) grub_xen_start_page_addr->cmd_line,
			       "e2e_fail_alloc=");
  if (c != NULL)
    e2e_fail_at = grub_strtoul (c + sizeof ("e2e_fail_alloc=") - 1, NULL, 10);
}

static int
e2e_fail (const char *fn, int line)
{
  if (e2e_fail_at < 0)
    return 0;
  e2e_alloc_no++;
  grub_printf ("E2E-HOOK alloc #%d %s line %d%s\n", e2e_alloc_no, fn, line,
	       e2e_alloc_no == e2e_fail_at ? " -> INJECTED FAILURE" : "");
  if (e2e_alloc_no != e2e_fail_at)
    return 0;
  grub_error (GRUB_ERR_OUT_OF_MEMORY, "e2e injected allocation failure");
  return 1;
}

#define grub_malloc(s) (e2e_fail ("malloc", __LINE__) ? NULL : grub_malloc (s))
#define grub_zalloc(s) (e2e_fail ("zalloc", __LINE__) ? NULL : grub_zalloc (s))
#define grub_calloc(n, s) (e2e_fail ("calloc", __LINE__) ? NULL : grub_calloc (n, s))
#define grub_realloc(p, s) (e2e_fail ("realloc", __LINE__) ? NULL : grub_realloc (p, s))
/* END E2E TEST HOOK */
