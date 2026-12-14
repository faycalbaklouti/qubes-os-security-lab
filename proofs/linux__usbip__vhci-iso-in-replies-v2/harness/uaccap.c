// uaccap: capture S16_LE mono 48 kHz through raw ALSA ioctls and check that the
// bytes continue the fake server's running counter (each byte == previous + 1).
#include <errno.h>
#include <fcntl.h>
#include <sound/asound.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

static struct snd_mask *pm(struct snd_pcm_hw_params *p, int n) { return &p->masks[n - SNDRV_PCM_HW_PARAM_FIRST_MASK]; }
static struct snd_interval *pi(struct snd_pcm_hw_params *p, int n) { return &p->intervals[n - SNDRV_PCM_HW_PARAM_FIRST_INTERVAL]; }

static void hw_any(struct snd_pcm_hw_params *p)
{
	memset(p, 0, sizeof(*p));
	for (int n = SNDRV_PCM_HW_PARAM_FIRST_MASK; n <= SNDRV_PCM_HW_PARAM_LAST_MASK; n++)
		memset(pm(p, n), 0xff, sizeof(struct snd_mask));
	for (int n = SNDRV_PCM_HW_PARAM_FIRST_INTERVAL; n <= SNDRV_PCM_HW_PARAM_LAST_INTERVAL; n++) {
		pi(p, n)->min = 0;
		pi(p, n)->max = ~0u;
	}
	p->rmask = ~0u;
	p->info = ~0u;
}

static void set_mask(struct snd_pcm_hw_params *p, int n, unsigned bit)
{
	memset(pm(p, n), 0, sizeof(struct snd_mask));
	pm(p, n)->bits[bit >> 5] = 1u << (bit & 31);
}

static void set_range(struct snd_pcm_hw_params *p, int n, unsigned lo, unsigned hi)
{
	pi(p, n)->min = lo;
	pi(p, n)->max = hi;
	pi(p, n)->integer = 1;
}

int main(int argc, char **argv)
{
	const char *dev = argc > 1 ? argv[1] : "/dev/snd/pcmC0D0c";
	int secs = argc > 2 ? atoi(argv[2]) : 2;
	int fd = open(dev, O_RDWR);
	if (fd < 0) { perror("UACCAP open"); return 1; }
	struct snd_pcm_hw_params hw;
	int ok = 0;
	for (int attempt = 0; attempt < 2 && !ok; attempt++) {
		hw_any(&hw);
		set_mask(&hw, SNDRV_PCM_HW_PARAM_ACCESS, SNDRV_PCM_ACCESS_RW_INTERLEAVED);
		set_mask(&hw, SNDRV_PCM_HW_PARAM_FORMAT, SNDRV_PCM_FORMAT_S16_LE);
		set_mask(&hw, SNDRV_PCM_HW_PARAM_SUBFORMAT, SNDRV_PCM_SUBFORMAT_STD);
		set_range(&hw, SNDRV_PCM_HW_PARAM_CHANNELS, 1, 1);
		set_range(&hw, SNDRV_PCM_HW_PARAM_RATE, 48000, 48000);
		if (attempt == 0) {
			set_range(&hw, SNDRV_PCM_HW_PARAM_PERIOD_SIZE, 2400, 2400);
			set_range(&hw, SNDRV_PCM_HW_PARAM_PERIODS, 8, 8);
		}
		ok = ioctl(fd, SNDRV_PCM_IOCTL_HW_PARAMS, &hw) == 0;
		if (!ok)
			printf("UACCAP HW_PARAMS attempt %d failed: %s\n", attempt, strerror(errno));
	}
	if (!ok)
		return 1;
	if (ioctl(fd, SNDRV_PCM_IOCTL_PREPARE) < 0) { perror("UACCAP PREPARE"); return 1; }
	static unsigned char buf[2400 * 2];
	size_t total = 0;
	unsigned breaks = 0, errors = 0;
	int have = 0, printed = 0;
	unsigned char prev = 0;
	time_t end = time(NULL) + secs;
	while (time(NULL) < end) {
		struct snd_xferi x = { .buf = buf, .frames = 2400 };
		if (ioctl(fd, SNDRV_PCM_IOCTL_READI_FRAMES, &x) < 0) {
			printf("UACCAP read error %d (%s)\n", errno, strerror(errno));
			if (errno == EPIPE && ++errors < 5) {
				ioctl(fd, SNDRV_PCM_IOCTL_PREPARE);
				continue;
			}
			break;
		}
		size_t n = (size_t)x.result * 2;
		if (!printed) {
			printf("UACCAP first bytes:");
			for (size_t i = 0; i < 32 && i < n; i++)
				printf(" %02x", buf[i]);
			printf("\n");
			printed = 1;
		}
		for (size_t i = 0; i < n; i++) {
			if (have && buf[i] != (unsigned char)(prev + 1))
				breaks++;
			prev = buf[i];
			have = 1;
		}
		total += n;
	}
	printf("UACCAP_DONE bytes=%zu breaks=%u\n", total, breaks);
	return 0;
}
