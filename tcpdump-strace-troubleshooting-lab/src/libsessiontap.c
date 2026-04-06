#define _GNU_SOURCE
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

__attribute__((constructor))
static void sessiontap_init(void) {
    int fd;
    char msg[256];
    ssize_t len;

    fd = open("/opt/trouble-lab/logs/sessiontap.log", O_WRONLY | O_CREAT | O_APPEND, 0644);
    if (fd < 0) {
        return;
    }

    len = snprintf(msg, sizeof(msg), "sessiontap active pid=%ld\n", (long)getpid());
    if (len > 0) {
        write(fd, msg, (size_t)len);
    }

    close(fd);
}
