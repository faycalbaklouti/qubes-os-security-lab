/*
 * A small stand-in for libhidapi. It has the real hidapi.h prototypes of the
 * repository (hidapi/hidapi/hidapi.h) and behaves like a device that sends
 * 64-byte reports. hid_close() frees the device, so a second hid_close() is a
 * double free and every call after it reads freed memory, which
 * AddressSanitizer reports. A handle that is never closed is counted in
 * mock_open_handles. Like libhidapi-libusb, hid_get_feature_report() skips
 * the first byte of the buffer when the report number is 0, and subtracts
 * it from the length.
 */
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#include "hidapi.h"

#define REPORT_SIZE 64
#define MAGIC 0x48494421u

size_t mock_last_length;
int mock_last_timeout;
int mock_open_handles;

struct hid_device_ {
	unsigned int magic;
	int fail;
};

static int
check(hid_device *dev)
{
	return dev->magic == MAGIC ? 0 : -1;
}

hid_device *
hid_open(unsigned short vendor_id, unsigned short product_id,
    const wchar_t *serial_number)
{
	hid_device *dev;

	(void)serial_number;
	if (vendor_id == 0xdead)
		return NULL;
	dev = calloc(1, sizeof(*dev));
	dev->magic = MAGIC;
	dev->fail = product_id == 0xfa11;
	mock_open_handles++;
	return dev;
}

hid_device *
hid_open_path(const char *path)
{
	return hid_open(0, strcmp(path, "/dev/fail") == 0 ? 0xfa11 : 1, NULL);
}

void
hid_close(hid_device *dev)
{
	mock_open_handles--;
	free(dev);
}

int
hid_write(hid_device *dev, const unsigned char *data, size_t length)
{
	(void)data;
	return check(dev) ? -1 : (int)length;
}

static int
fill(hid_device *dev, unsigned char *data, size_t length, unsigned char byte)
{
	size_t n = length < REPORT_SIZE ? length : REPORT_SIZE;

	mock_last_length = length;
	if (check(dev) || dev->fail)
		return -1;
	memset(data, byte, n);
	return (int)n;
}

int
hid_read_timeout(hid_device *dev, unsigned char *data, size_t length,
    int milliseconds)
{
	mock_last_timeout = milliseconds;
	return fill(dev, data, length, 0xaa);
}

int
hid_read(hid_device *dev, unsigned char *data, size_t length)
{
	mock_last_timeout = -1;
	return fill(dev, data, length, 0xaa);
}

int
hid_set_nonblocking(hid_device *dev, int nonblock)
{
	(void)nonblock;
	return check(dev);
}

int
hid_send_feature_report(hid_device *dev, const unsigned char *data,
    size_t length)
{
	(void)data;
	return check(dev) ? -1 : (int)length;
}

int
hid_get_feature_report(hid_device *dev, unsigned char *data, size_t length)
{
	int skipped = 0, n;

	if (data[0] == 0) {
		data++;
		length--;
		skipped = 1;
	}
	n = fill(dev, data, length, 0xbb);
	return n < 0 ? n : n + skipped;
}

struct hid_device_info *
hid_enumerate(unsigned short vendor_id, unsigned short product_id)
{
	(void)vendor_id;
	(void)product_id;
	return NULL;
}

void
hid_free_enumeration(struct hid_device_info *devs)
{
	(void)devs;
}

int
hid_get_manufacturer_string(hid_device *dev, wchar_t *string, size_t maxlen)
{
	(void)maxlen;
	wcscpy(string, L"mock");
	return check(dev);
}

int
hid_get_product_string(hid_device *dev, wchar_t *string, size_t maxlen)
{
	(void)maxlen;
	wcscpy(string, L"mock");
	return check(dev);
}

int
hid_get_serial_number_string(hid_device *dev, wchar_t *string, size_t maxlen)
{
	(void)maxlen;
	wcscpy(string, L"0001");
	return check(dev);
}

const wchar_t *
hid_error(hid_device *dev)
{
	return check(dev) ? L"freed" : L"mock error";
}
