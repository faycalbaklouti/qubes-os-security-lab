// vattach: connect to a USB/IP server and hand the socket to vhci_hcd,
// the same sysfs write that qubes-usb-proxy's usb-import does.
#include <arpa/inet.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

int main(int argc, char **argv)
{
	if (argc < 6) {
		fprintf(stderr, "usage: vattach HOST PORT RHPORT SPEED DEVID\n");
		return 2;
	}
	int port = atoi(argv[2]), rhport = atoi(argv[3]), speed = atoi(argv[4]);
	unsigned devid = strtoul(argv[5], NULL, 0);
	int s = -1;
	for (int tries = 0; tries < 50 && s < 0; tries++) {
		struct sockaddr_in sa = { .sin_family = AF_INET, .sin_port = htons(port) };
		inet_pton(AF_INET, argv[1], &sa.sin_addr);
		s = socket(AF_INET, SOCK_STREAM, 0);
		if (connect(s, (struct sockaddr *)&sa, sizeof(sa)) != 0) {
			close(s);
			s = -1;
			usleep(200000);
		}
	}
	if (s < 0) {
		perror("VATTACH connect");
		return 1;
	}
	int one = 1;
	setsockopt(s, IPPROTO_TCP, TCP_NODELAY, &one, sizeof(one));
	char buf[128];
	int n = snprintf(buf, sizeof(buf), "%d %d %u %d", rhport, s, devid, speed);
	int fd = open("/sys/devices/platform/vhci_hcd.0/attach", O_WRONLY);
	if (fd < 0 || write(fd, buf, n) != n) {
		perror("VATTACH attach");
		return 1;
	}
	close(fd);
	printf("VATTACH_OK %s\n", buf);
	return 0;
}
