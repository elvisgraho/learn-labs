#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#define CONFIG_PATH "/opt/trouble-lab/exercises/09-exec/release-auditor.conf"

struct app_config {
    char helper_path[256];
    char manifest_path[256];
};

static void trim(char *s) {
    size_t len = strlen(s);
    while (len > 0 && (s[len - 1] == '\n' || s[len - 1] == '\r' || s[len - 1] == ' ' || s[len - 1] == '\t')) {
        s[--len] = '\0';
    }
}

static int load_config(struct app_config *cfg) {
    FILE *fp = fopen(CONFIG_PATH, "r");
    char line[512];

    if (fp == NULL) {
        return -1;
    }

    memset(cfg, 0, sizeof(*cfg));

    while (fgets(line, sizeof(line), fp) != NULL) {
        char *eq = strchr(line, '=');
        if (eq == NULL) {
            continue;
        }

        *eq = '\0';
        trim(line);
        trim(eq + 1);

        if (strcmp(line, "HELPER_PATH") == 0) {
            snprintf(cfg->helper_path, sizeof(cfg->helper_path), "%s", eq + 1);
        } else if (strcmp(line, "MANIFEST_PATH") == 0) {
            snprintf(cfg->manifest_path, sizeof(cfg->manifest_path), "%s", eq + 1);
        }
    }

    fclose(fp);
    return 0;
}

int main(void) {
    struct app_config cfg;
    pid_t pid;
    int status;
    char *argv[3];

    if (load_config(&cfg) != 0) {
        fprintf(stderr, "fatal: release audit failed\n");
        return 1;
    }

    pid = fork();
    if (pid < 0) {
        fprintf(stderr, "fatal: release audit failed\n");
        return 2;
    }

    if (pid == 0) {
        argv[0] = cfg.helper_path;
        argv[1] = cfg.manifest_path;
        argv[2] = NULL;
        execv(cfg.helper_path, argv);
        _exit(127);
    }

    if (waitpid(pid, &status, 0) < 0) {
        fprintf(stderr, "fatal: release audit failed\n");
        return 3;
    }

    if (!WIFEXITED(status) || WEXITSTATUS(status) != 0) {
        fprintf(stderr, "fatal: release audit failed\n");
        return 4;
    }

    printf("release-auditor: manifest validated successfully\n");
    return 0;
}
