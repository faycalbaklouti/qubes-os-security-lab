/*
 * Runs the real module/dummy_psu.c in user space with stand-ins for the kernel
 * interfaces (kmock/linux/). One test per process: ./harness NAME.
 * Built with AddressSanitizer and UBSan: a string without terminating NUL or a
 * NULL pointer ends the process with an error.
 */
#include <linux/kernel.h>
#include <linux/module.h>
#include <linux/power_supply.h>

int kmock_locks_held;
int kmock_allocs_left = -1;
int kmock_changed;
int kmock_registered;
int kmock_unlocked_copies;
int kmock_read_on_register;

#include "dummy_psu.c"

static struct file filep;

static void fail(const char *what)
{
	fprintf(stderr, "FAIL: %s\n", what);
	exit(1);
}
#define CHECK(cond) do { if (!(cond)) fail(#cond); } while (0)

/* A user buffer of exactly MAX_KEYLENGTH bytes without a NUL. */
static void no_nul(char *buf)
{
	memset(buf, 'A', MAX_KEYLENGTH);
}

static long create(const char *type, const char *name)
{
	struct ioctl_psu spec;

	memset(&spec, 0, sizeof(spec));
	snprintf(spec.dev_type, sizeof(spec.dev_type), "%s", type);
	snprintf(spec.dev_name, sizeof(spec.dev_name), "%s", name);
	return dummy_psu_ioctl(&filep, IOCTL_PSU_CREATE, (unsigned long)&spec);
}

static long add(unsigned int cmd, const char *str)
{
	char buf[MAX_KEYLENGTH];

	memset(buf, 0, sizeof(buf));
	snprintf(buf, sizeof(buf), "%s", str);
	return dummy_psu_ioctl(&filep, cmd, (unsigned long)buf);
}

static long update(const char *psp, const char *val)
{
	struct ioctl_pspval pv;

	memset(&pv, 0, sizeof(pv));
	snprintf(pv.psp, sizeof(pv.psp), "%s", psp);
	snprintf(pv.val, sizeof(pv.val), "%s", val);
	return dummy_psu_ioctl(&filep, IOCTL_PSU_UPDATE_PROPVAL, (unsigned long)&pv);
}

static long reg(void)
{
	return dummy_psu_ioctl(&filep, IOCTL_PSU_REGISTER, 0);
}

static void release(void)
{
	dummy_psu_release(NULL, &filep);
	CHECK(kmock_registered == 0);
}

static struct psu *psu(void)
{
	return filep.private_data;
}

/* Every ioctl that reads its argument runs with a mutex held. */
static void t_ioctls_hold_the_lock(void)
{
	CHECK(create("POWER_SUPPLY_TYPE_MAINS", "AC") == 0);
	CHECK(add(IOCTL_PSU_ADD_PSP, "POWER_SUPPLY_PROP_ONLINE") == 0);
	CHECK(add(IOCTL_PSU_ADD_SUPPLIED_TO, "BAT0") == 0);
	CHECK(add(IOCTL_PSU_ADD_USB_TYPE, "POWER_SUPPLY_USB_TYPE_SDP") == 0);
	CHECK(reg() == 0);
	CHECK(update("POWER_SUPPLY_PROP_ONLINE", "1") == 0);
	CHECK(kmock_unlocked_copies == 0);
	CHECK(kmock_locks_held == 0);
	release();
}

static void t_device_mode(void)
{
	CHECK(dummy_psu_dev.mode == 0600);
}

/* The core reads the properties while it registers the supply, before the
 * ioctl returns. */
static void t_read_while_registering(void)
{
	kmock_read_on_register = 1;
	CHECK(create("POWER_SUPPLY_TYPE_BATTERY", "BAT0") == 0);
	CHECK(add(IOCTL_PSU_ADD_PSP, "POWER_SUPPLY_PROP_STATUS") == 0);
	CHECK(reg() == 0);
	CHECK(psu()->psy->drv_data == psu());
	release();
}

/* A normal supply: properties, values, reading them back. */
static void t_battery_values(void)
{
	union power_supply_propval v;

	CHECK(create("POWER_SUPPLY_TYPE_BATTERY", "BAT0") == 0);
	CHECK(add(IOCTL_PSU_ADD_PSP, "POWER_SUPPLY_PROP_STATUS") == 0);
	CHECK(add(IOCTL_PSU_ADD_PSP, "POWER_SUPPLY_PROP_CAPACITY") == 0);
	CHECK(add(IOCTL_PSU_ADD_PSP, "POWER_SUPPLY_PROP_MODEL_NAME") == 0);
	CHECK(reg() == 0);
	CHECK(update("POWER_SUPPLY_PROP_STATUS", "charging") == 0);
	CHECK(update("POWER_SUPPLY_PROP_CAPACITY", "42") == 0);
	CHECK(update("POWER_SUPPLY_PROP_MODEL_NAME", "model x") == 0);
	CHECK(psu()->psy->desc->get_property(psu()->psy, POWER_SUPPLY_PROP_STATUS, &v) == 0);
	CHECK(v.intval == POWER_SUPPLY_STATUS_CHARGING);
	CHECK(psu()->psy->desc->get_property(psu()->psy, POWER_SUPPLY_PROP_CAPACITY, &v) == 0);
	CHECK(v.intval == 42);
	CHECK(psu()->psy->desc->get_property(psu()->psy, POWER_SUPPLY_PROP_MODEL_NAME, &v) == 0);
	CHECK(strcmp(v.strval, "model x") == 0);
	release();
}

static void t_mains_supplicant(void)
{
	CHECK(create("POWER_SUPPLY_TYPE_MAINS", "AC") == 0);
	CHECK(add(IOCTL_PSU_ADD_SUPPLIED_TO, "BAT0") == 0);
	CHECK(psu()->num_supplicants == 1);
	CHECK(reg() == 0);
	release();
}

static void t_unterminated_supplied_to(void)
{
	char buf[MAX_KEYLENGTH];

	CHECK(create("POWER_SUPPLY_TYPE_MAINS", "AC") == 0);
	no_nul(buf);
	(void)dummy_psu_ioctl(&filep, IOCTL_PSU_ADD_SUPPLIED_TO, (unsigned long)buf);
	release();
}

static void t_unterminated_update_value(void)
{
	struct ioctl_pspval pv;

	CHECK(create("POWER_SUPPLY_TYPE_BATTERY", "BAT0") == 0);
	CHECK(add(IOCTL_PSU_ADD_PSP, "POWER_SUPPLY_PROP_CAPACITY") == 0);
	CHECK(reg() == 0);
	memset(&pv, 0, sizeof(pv));
	strcpy(pv.psp, "POWER_SUPPLY_PROP_CAPACITY");
	memset(pv.val, '1', MAX_KEYLENGTH);
	(void)dummy_psu_ioctl(&filep, IOCTL_PSU_UPDATE_PROPVAL, (unsigned long)&pv);
	release();
}

/* The loop over the properties must not read props[num_properties]. */
static void t_update_unknown_property(void)
{
	int i;

	CHECK(create("POWER_SUPPLY_TYPE_BATTERY", "BAT0") == 0);
	for (i = 0; i < MAX_PSU_PROPS; i++)
		CHECK(add(IOCTL_PSU_ADD_PSP, "POWER_SUPPLY_PROP_STATUS") == 0);
	/* num_usb_types follows props[] in the object: its value 3 is PRESENT */
	for (i = 0; i < 3; i++)
		CHECK(add(IOCTL_PSU_ADD_USB_TYPE, "POWER_SUPPLY_USB_TYPE_SDP") == 0);
	CHECK(reg() == 0);
	CHECK(POWER_SUPPLY_PROP_PRESENT == 3);
	(void)update("POWER_SUPPLY_PROP_PRESENT", "1");
	CHECK(kmock_changed == 0);
	release();
}

static void t_create_without_memory(void)
{
	kmock_allocs_left = 0;
	CHECK(create("POWER_SUPPLY_TYPE_BATTERY", "BAT0") == -ENOMEM);
	CHECK(filep.private_data == NULL);
}

static void t_supplicant_without_memory(void)
{
	CHECK(create("POWER_SUPPLY_TYPE_MAINS", "AC") == 0);
	kmock_allocs_left = 0;
	CHECK(add(IOCTL_PSU_ADD_SUPPLIED_TO, "BAT0") == -ENOMEM);
	kmock_allocs_left = -1;
	CHECK(psu()->num_supplicants == 0);
	release();
}

/* USB_C is a name that the kernel gives, but the table has no entry for it. */
static void t_unknown_type_name(void)
{
	CHECK(create("POWER_SUPPLY_TYPE_USB_C", "USBC0") == 0);
	CHECK((int)psu()->desc.type == POWER_SUPPLY_TYPE_UNKNOWN);
	release();
}

static void t_wrong_enum_for_property(void)
{
	CHECK(create("POWER_SUPPLY_TYPE_BATTERY", "BAT0") == 0);
	CHECK(add(IOCTL_PSU_ADD_PSP, "POWER_SUPPLY_TYPE_BATTERY") != 0);
	CHECK(psu()->num_properties == 0);
	release();
}

static void t_change_after_register(void)
{
	CHECK(create("POWER_SUPPLY_TYPE_BATTERY", "BAT0") == 0);
	CHECK(add(IOCTL_PSU_ADD_PSP, "POWER_SUPPLY_PROP_STATUS") == 0);
	CHECK(reg() == 0);
	CHECK(add(IOCTL_PSU_ADD_PSP, "POWER_SUPPLY_PROP_CAPACITY") == -EBUSY);
	CHECK(add(IOCTL_PSU_ADD_USB_TYPE, "POWER_SUPPLY_USB_TYPE_SDP") == -EBUSY);
	CHECK(add(IOCTL_PSU_ADD_SUPPLIED_TO, "BAT0") == -EBUSY);
	CHECK(reg() == -EBUSY);
	release();
}

static const struct {
	const char *name;
	void (*fn)(void);
} tests[] = {
	{ "device_mode", t_device_mode },
	{ "ioctls_hold_the_lock", t_ioctls_hold_the_lock },
	{ "read_while_registering", t_read_while_registering },
	{ "battery_values", t_battery_values },
	{ "mains_supplicant", t_mains_supplicant },
	{ "unterminated_supplied_to", t_unterminated_supplied_to },
	{ "unterminated_update_value", t_unterminated_update_value },
	{ "update_unknown_property", t_update_unknown_property },
	{ "create_without_memory", t_create_without_memory },
	{ "supplicant_without_memory", t_supplicant_without_memory },
	{ "unknown_type_name", t_unknown_type_name },
	{ "wrong_enum_for_property", t_wrong_enum_for_property },
	{ "change_after_register", t_change_after_register },
};

int main(int argc, char **argv)
{
	size_t i;

	if (argc != 2)
		return 2;
	if (!strcmp(argv[1], "--list")) {
		for (i = 0; i < sizeof(tests) / sizeof(tests[0]); i++)
			puts(tests[i].name);
		return 0;
	}
	for (i = 0; i < sizeof(tests) / sizeof(tests[0]); i++) {
		if (!strcmp(argv[1], tests[i].name)) {
			dummy_psu_open(NULL, &filep);
			tests[i].fn();
			puts("ok");
			return 0;
		}
	}
	return 2;
}
