/*
 * Copyright (c) 2026 Andreas Neofytou
 * SPDX-License-Identifier: MIT
 *
 * Minimal android.system.net.netd@1.1::INetd for Sailfish OS.
 *
 * Qualcomm's netmgrd blocks at startup until this service exists, and until
 * then the modem refuses every data call (ofono: "Unexpected data call status
 * 4100"). The real netd can't run here: it installs Android's policy routing
 * and firewall, which cuts off the interfaces connman manages.
 *
 * Every request is answered with OK and nothing is configured. netmgrd only
 * uses the OEM network for its own side channels (IMS proxy, link local), not
 * for the ordinary internet connection, which ofono and connman set up.
 */

#include <gbinder.h>
#include <glib.h>
#include <glib-unix.h>
#include <stdio.h>

#define NETD_1_0 "android.system.net.netd@1.0::INetd"
#define NETD_1_1 "android.system.net.netd@1.1::INetd"

/* HIDL numbers the methods of a derived interface after the inherited ones */
enum netd_methods {
    CREATE_OEM_NETWORK = GBINDER_FIRST_CALL_TRANSACTION,
    DESTROY_OEM_NETWORK,
    ADD_ROUTE_TO_OEM_NETWORK,
    REMOVE_ROUTE_FROM_OEM_NETWORK,
    ADD_INTERFACE_TO_OEM_NETWORK,
    REMOVE_INTERFACE_FROM_OEM_NETWORK,
    SET_IP_FORWARD_ENABLE,
    SET_FORWARDING_BETWEEN_INTERFACES
};

#define STATUS_OK       0

/* What netd itself would return for network id 1, the first OEM network */
#define OEM_NET_HANDLE  ((G_GUINT64_CONSTANT(1) << 32) | 0xcafed00d)
#define OEM_PACKET_MARK 0x000f0001

static GBinderLocalReply*
netd_transact(
    GBinderLocalObject* obj,
    GBinderRemoteRequest* req,
    guint code,
    guint flags,
    int* status,
    void* user_data)
{
    const char* iface = gbinder_remote_request_interface(req);
    GBinderLocalReply* reply;
    GBinderWriter writer;

    if ((g_strcmp0(iface, NETD_1_0) && g_strcmp0(iface, NETD_1_1)) ||
        code < CREATE_OEM_NETWORK || code > SET_FORWARDING_BETWEEN_INTERFACES) {
        /* Debug queries such as lshal's end up here too */
        g_printerr("Unexpected call %s %u\n", iface, code);
        *status = GBINDER_STATUS_FAILED;
        return NULL;
    }

    g_print("%s call %u from pid %d\n", iface, code,
        (int)gbinder_remote_request_sender_pid(req));

    reply = gbinder_local_object_new_reply(obj);
    gbinder_local_reply_init_writer(reply, &writer);
    gbinder_writer_append_int32(&writer, GBINDER_STATUS_OK);
    if (code == CREATE_OEM_NETWORK) {
        gbinder_writer_append_int64(&writer, OEM_NET_HANDLE);
        gbinder_writer_append_int32(&writer, OEM_PACKET_MARK);
    }
    gbinder_writer_append_int32(&writer, STATUS_OK);
    *status = GBINDER_STATUS_OK;
    return reply;
}

static gboolean
quit(
    gpointer loop)
{
    g_main_loop_quit(loop);
    return G_SOURCE_CONTINUE;
}

int
main(void)
{
    static const char* const ifaces[] = { NETD_1_1, NETD_1_0, NULL };
    GMainLoop* loop = g_main_loop_new(NULL, FALSE);
    GBinderServiceManager* sm = gbinder_servicemanager_new(GBINDER_DEFAULT_HWBINDER);
    GBinderLocalObject* obj;
    GBinderServiceName* name;

    if (!sm) {
        g_printerr("No " GBINDER_DEFAULT_HWBINDER "\n");
        return 1;
    }

    setvbuf(stdout, NULL, _IOLBF, 0);
    obj = gbinder_servicemanager_new_local_object2(sm, ifaces, netd_transact, NULL);

    /* Registers now and again whenever the service manager (re)appears */
    name = gbinder_servicename_new(sm, obj, "default");

    g_unix_signal_add(SIGTERM, quit, loop);
    g_unix_signal_add(SIGINT, quit, loop);
    g_main_loop_run(loop);

    gbinder_servicename_unref(name);
    gbinder_local_object_drop(obj);
    gbinder_servicemanager_unref(sm);
    g_main_loop_unref(loop);
    return 0;
}
