/*
 * Stand-ins for the libxenstore and libxenctrl calls that
 * tools/console/client/main.c makes, so that the unmodified main.c can run
 * without Xen. The "xenstore" is a FIFO: one byte in it makes the watch fire.
 * The first xs_read() returns the path of a pty, later ones return NULL,
 * which ends the console loop the way a vanished domain does.
 */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <xenstore.h>
#include <xenctrl.h>

static int xs_fd = -1;
static int reads;

struct xs_handle *xs_open(unsigned long flags)
{
	xs_fd = open(getenv("STUB_XS_FIFO"), O_RDWR);
	return xs_fd < 0 ? NULL : (struct xs_handle *)&xs_fd;
}

int xs_fileno(struct xs_handle *h)
{
	return xs_fd;
}

char *xs_get_domain_path(struct xs_handle *h, unsigned int domid)
{
	return strdup("/local/domain/1");
}

bool xs_watch(struct xs_handle *h, const char *path, const char *token)
{
	return true;
}

char **xs_read_watch(struct xs_handle *h, unsigned int *num)
{
	char c;

	if (read(xs_fd, &c, 1) != 1)
		return NULL;
	return calloc(2, sizeof(char *));
}

void *xs_read(struct xs_handle *h, xs_transaction_t t, const char *path,
	      unsigned int *len)
{
	return reads++ ? NULL : strdup(getenv("STUB_PTY"));
}

xc_interface *xc_interface_open(void *a, void *b, unsigned int c)
{
	return NULL;
}

int xc_interface_close(xc_interface *xch)
{
	return 0;
}

int xc_domain_getinfo_single(xc_interface *xch, unsigned int domid,
			     xc_domaininfo_t *info)
{
	return -1;
}
