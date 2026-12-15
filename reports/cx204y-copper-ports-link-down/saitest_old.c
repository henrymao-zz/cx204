/* Cross-check: bring the AC5X up with the AsterNOS (SONiC V5.2R018P02)
 * Marvell SAI 1.6.3 / CPSS 4.3.12 library and its own hwsku (hwId=alleyCat5x),
 * enable the copper ports and poll the MAC link status of ports 0 and 1
 * (Ethernet1/Ethernet2, loopback cable). Built against the 1.6.3 headers. */
#include <sai.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <dlfcn.h>

static const char *keys[] = { "mode", "hwId", "SAI_INIT_CONFIG_FILE", NULL };
static const char *vals[] = { "1", "alleyCat5x", "/tmp/asternos-sai/hwsku/profile.ini", NULL };

static const char *profile_get_value(sai_switch_profile_id_t id, const char *variable)
{
	int i;
	(void)id;
	for (i = 0; keys[i]; i++)
		if (strcmp(keys[i], variable) == 0)
			return vals[i];
	return NULL;
}

static int profile_get_next_value(sai_switch_profile_id_t id, const char **variable, const char **value)
{
	static int it = 0;
	(void)id;
	if (value == NULL) { it = 0; return 0; }
	if (keys[it] == NULL) return -1;
	*variable = keys[it]; *value = vals[it]; it++;
	return 0;
}

static const sai_service_method_table_t services = { profile_get_value, profile_get_next_value };

static void port_state_change_cb(sai_object_id_t port_id, sai_port_oper_status_t status, uint32_t attr_count,
				 const sai_attribute_t *attr_list)
{
	(void)attr_count; (void)attr_list;
	printf("  PORT STATE CHANGE: port 0x%lx -> %d\n", (unsigned long)port_id, (int)status);
}

/* SAI entry points and CPSS APIs exported by libsai, resolved at runtime so the
 * test does not need the AsterNOS runtime libraries at link time. */
static sai_status_t (*p_sai_api_initialize)(uint64_t, const sai_service_method_table_t *);
static sai_status_t (*p_sai_api_query)(sai_api_t, void **);
static int (*cpssDxChPortLinkStatusGet)(unsigned char, unsigned int, int *);
static int (*cpssDxChPortEnableGet)(unsigned char, unsigned int, int *);
static int (*cpssDxChPortSpeedGet)(unsigned char, unsigned int, int *);
static int (*cpssDxChPortInterfaceModeGet)(unsigned char, unsigned int, int *);
static int (*cpssDxChPortSerdesSignalDetectGet)(unsigned char, unsigned int, int *);
static int (*cpssDxChPortEnableSet)(unsigned char, unsigned int, int);

#define sai_api_initialize p_sai_api_initialize
#define sai_api_query p_sai_api_query

static int resolve(void)
{
	/* the AsterNOS library relies on the C++ ABI runtime without listing it */
	if (!dlopen("libstdc++.so.6", RTLD_NOW | RTLD_GLOBAL)) {
		printf("dlopen libstdc++: %s\n", dlerror());
		return -1;
	}
	void *h = dlopen("libsai.so", RTLD_NOW);
	if (!h) { printf("dlopen: %s\n", dlerror()); return -1; }
#define SYM(x) x = dlsym(h, #x); if (!x) { printf("dlsym %s: %s\n", #x, dlerror()); return -1; }
	p_sai_api_initialize = dlsym(h, "sai_api_initialize");
	p_sai_api_query = dlsym(h, "sai_api_query");
	if (!p_sai_api_initialize || !p_sai_api_query) { printf("dlsym sai: %s\n", dlerror()); return -1; }
	SYM(cpssDxChPortLinkStatusGet)
	SYM(cpssDxChPortEnableGet)
	SYM(cpssDxChPortSpeedGet)
	SYM(cpssDxChPortInterfaceModeGet)
	SYM(cpssDxChPortSerdesSignalDetectGet)
	cpssDxChPortEnableSet = dlsym(h, "cpssDxChPortEnableSet");
	return 0;
}

static double now(void)
{
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	return ts.tv_sec + ts.tv_nsec / 1e9;
}

int main(int argc, char **argv)
{
	sai_switch_api_t *sw = NULL;
	sai_port_api_t *port = NULL;
	sai_attribute_t attrs[3];
	sai_object_id_t sid = 0;
	sai_status_t st;
	sai_object_list_t ports;
	sai_object_id_t *portlist = NULL;
	int loops = argc > 1 ? atoi(argv[1]) : 10;
	double t0, t1;
	int i, p;

	setvbuf(stdout, NULL, _IONBF, 0);
	if (resolve() != 0)
		return 3;
	t0 = now();
	st = sai_api_initialize(0, &services);
	t1 = now();
	printf("AsterNOS libsai: sai_api_initialize status=0x%x (%.3fs)\n", st, t1 - t0);
	if (st != SAI_STATUS_SUCCESS)
		return 1;

	sai_api_query(SAI_API_SWITCH, (void **)&sw);
	sai_api_query(SAI_API_PORT, (void **)&port);

	memset(attrs, 0, sizeof(attrs));
	attrs[0].id = SAI_SWITCH_ATTR_INIT_SWITCH;
	attrs[0].value.booldata = true;
	attrs[1].id = SAI_SWITCH_ATTR_SRC_MAC_ADDRESS;
	memcpy(attrs[1].value.mac, "\x60\xeb\x5a\x01\x92\xd3", 6);
	attrs[2].id = SAI_SWITCH_ATTR_PORT_STATE_CHANGE_NOTIFY;
	attrs[2].value.ptr = (void *)port_state_change_cb;

	t0 = now();
	st = sw->create_switch(&sid, 3, attrs);
	t1 = now();
	printf("sai_create_switch status=0x%x (%.3fs) switch_id=0x%lx\n", st, t1 - t0, (unsigned long)sid);
	/* CPSS and its port manager are up even if the SAI switch creation failed
	 * (AsterNOS SAI needs PTP, which Ubuntu cannot provide): keep going and
	 * poll the MAC link of the copper ports directly through CPSS. */
	cpssDxChPortEnableSet(0, 0, 1);
	cpssDxChPortEnableSet(0, 1, 1);

	/* Bring every front-panel port administratively up, as SONiC portsorch does. */
	memset(&attrs[0], 0, sizeof(attrs[0]));
	attrs[0].id = SAI_SWITCH_ATTR_PORT_LIST;
	attrs[0].value.objlist.count = 0;
	attrs[0].value.objlist.list = NULL;
	sw->get_switch_attribute(sid, 1, attrs);
	ports.count = attrs[0].value.objlist.count;
	portlist = calloc(ports.count ? ports.count : 1, sizeof(sai_object_id_t));
	attrs[0].value.objlist.list = portlist;
	sw->get_switch_attribute(sid, 1, attrs);
	printf("ports: %u\n", ports.count);
	for (i = 0; i < (int)ports.count; i++) {
		sai_attribute_t a[2];
		sai_u32_list_t lanes;
		uint32_t lanebuf[8];
		memset(a, 0, sizeof(a));
		lanes.count = 8; lanes.list = lanebuf;
		a[0].id = SAI_PORT_ATTR_HW_LANE_LIST;
		a[0].value.u32list = lanes;
		if (port->get_port_attribute(portlist[i], 1, a) != SAI_STATUS_SUCCESS)
			continue;
		a[0].id = SAI_PORT_ATTR_ADMIN_STATE;
		a[0].value.booldata = true;
		port->set_port_attribute(portlist[i], a);
	}
	printf("all ports set admin up\n");

	for (i = 0; i < loops; i++) {
		int up0 = -1, up1 = -1, sd0 = -1;
		cpssDxChPortLinkStatusGet(0, 0, &up0);
		cpssDxChPortLinkStatusGet(0, 1, &up1);
		cpssDxChPortSerdesSignalDetectGet(0, 0, &sd0);
		printf("t+%2ds: port0 link=%d port1 link=%d port0 signal=%d\n", i * 2, up0, up1, sd0);
		if (up0 && up1)
			break;
		sleep(2);
	}
	for (p = 0; p < 2; p++) {
		int en = -1, sp = -1, md = -1;
		cpssDxChPortEnableGet(0, p, &en);
		cpssDxChPortSpeedGet(0, p, &sp);
		cpssDxChPortInterfaceModeGet(0, p, &md);
		printf("cpss port %d: enable=%d speed=%d ifmode=%d\n", p, en, sp, md);
	}
	return 0;
}
