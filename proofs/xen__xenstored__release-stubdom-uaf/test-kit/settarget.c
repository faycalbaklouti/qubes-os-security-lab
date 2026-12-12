/* Issue XS_SET_TARGET(stub, guest) through libxenstore, as libxl does
 * when it creates a device model stub domain (libxl_dm.c). */
#include <stdio.h>
#include <stdlib.h>
#include <xenstore.h>

int main(int argc, char **argv)
{
	struct xs_handle *xsh;

	if (argc != 3) {
		fprintf(stderr, "usage: %s <stub-domid> <guest-domid>\n", argv[0]);
		return 2;
	}
	xsh = xs_open(0);
	if (!xsh) {
		perror("xs_open");
		return 1;
	}
	if (!xs_set_target(xsh, atoi(argv[1]), atoi(argv[2]))) {
		perror("xs_set_target");
		return 1;
	}
	printf("XS_SET_TARGET stub=%s guest=%s: OK\n", argv[1], argv[2]);
	xs_close(xsh);
	return 0;
}
