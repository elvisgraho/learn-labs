#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#define CREDS_PATH "/opt/trouble-lab/busybox/secrets/object-store.env"
#define LOG_PATH "/opt/trouble-lab/logs/backup-agent.log"

static void trim_newline(char *s) {
    size_t len = strlen(s);
    while (len > 0 && (s[len - 1] == '\n' || s[len - 1] == '\r')) {
        s[--len] = '\0';
    }
}

static void log_refresh(const char *bucket_name) {
    FILE *log_fp;
    time_t now;
    char ts[64];
    struct tm tm_now;

    log_fp = fopen(LOG_PATH, "a");
    if (log_fp == NULL) {
        return;
    }

    now = time(NULL);
    gmtime_r(&now, &tm_now);
    strftime(ts, sizeof(ts), "%Y-%m-%dT%H:%M:%SZ", &tm_now);
    fprintf(log_fp, "%s refreshed object-store credentials for bucket=%s\n", ts, bucket_name);
    fclose(log_fp);
}

int main(void) {
    char line[256];
    char bucket_name[128];

    while (1) {
        FILE *fp = fopen(CREDS_PATH, "r");
        if (fp == NULL) {
            sleep(20);
            continue;
        }

        bucket_name[0] = '\0';
        while (fgets(line, sizeof(line), fp) != NULL) {
            trim_newline(line);
            if (strncmp(line, "BUCKET_NAME=", 12) == 0) {
                snprintf(bucket_name, sizeof(bucket_name), "%s", line + 12);
            }
        }

        fclose(fp);
        if (bucket_name[0] != '\0') {
            log_refresh(bucket_name);
        }

        sleep(20);
    }
}
