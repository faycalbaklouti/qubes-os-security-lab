/* Force-included into libqrexec/process_io.c only (H2): its buffers are freed
 * after an input that left process_io() through exit(). */
#include <stdlib.h>
void *u21_malloc_tracked(size_t n);
void u21_free_tracked(void *p);
#define malloc(n) u21_malloc_tracked(n)
#define free(p) u21_free_tracked(p)
