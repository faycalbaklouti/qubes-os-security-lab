#include <arpa/inet.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

#define NSOCK 8

int main(int argc, char **argv)
{
	struct sockaddr_in dst[2];
	static char buf[65536];
	int s[NSOCK], port, count, size, i, sent = 0, errors = 0;

	if (argc < 6) {
		fprintf(stderr, "usage: udpburst dst1 dst2 port count size\n");
		return 2;
	}
	port = atoi(argv[3]);
	count = atoi(argv[4]);
	size = atoi(argv[5]);
	if (size <= 0 || size > (int)sizeof(buf))
		return 2;
	memset(buf, 'x', sizeof(buf));
	for (i = 0; i < 2; i++) {
		memset(&dst[i], 0, sizeof(dst[i]));
		dst[i].sin_family = AF_INET;
		dst[i].sin_port = htons(port);
		if (inet_pton(AF_INET, argv[1 + i], &dst[i].sin_addr) != 1)
			return 2;
	}
	for (i = 0; i < NSOCK; i++)
		s[i] = socket(AF_INET, SOCK_DGRAM, 0);
	for (i = 0; i < 2 * count; i++) {
		if (sendto(s[i % NSOCK], buf, size, 0, (struct sockaddr *)&dst[i & 1],
			   sizeof(dst[0])) < 0)
			errors++;
		else
			sent++;
	}
	printf("udpburst sent=%d errors=%d\n", sent, errors);
	return 0;
}
