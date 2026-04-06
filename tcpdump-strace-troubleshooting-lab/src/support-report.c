#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int print_line(const char *path, const char *label) {
    FILE *fp;
    char buf[256];

    fp = fopen(path, "r");
    if (fp == NULL) {
        return -1;
    }

    if (fgets(buf, sizeof(buf), fp) == NULL) {
        fclose(fp);
        return -1;
    }

    fclose(fp);
    buf[strcspn(buf, "\r\n")] = '\0';
    printf("%s=%s\n", label, buf);
    return 0;
}

int main(void) {
    if (print_line("/etc/hostname", "hostname") != 0) {
        fprintf(stderr, "support-report: failed to read hostname\n");
        return 1;
    }

    if (print_line("/etc/machine-id", "machine_id") != 0) {
        fprintf(stderr, "support-report: failed to read machine-id\n");
        return 2;
    }

    printf("support-report: host profile generated\n");
    return 0;
}
