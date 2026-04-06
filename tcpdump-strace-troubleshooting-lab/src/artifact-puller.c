#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define CONFIG_PATH "/opt/trouble-lab/exercises/06-auth/artifact-puller.conf"

struct app_config {
    char repo_host[128];
    char repo_token_file[256];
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

        if (strcmp(line, "REPO_HOST") == 0) {
            snprintf(cfg->repo_host, sizeof(cfg->repo_host), "%s", eq + 1);
        } else if (strcmp(line, "REPO_TOKEN_FILE") == 0) {
            snprintf(cfg->repo_token_file, sizeof(cfg->repo_token_file), "%s", eq + 1);
        }
    }

    fclose(fp);
    return 0;
}

int main(void) {
    struct app_config cfg;
    FILE *fp;
    char token[128];

    if (load_config(&cfg) != 0) {
        fprintf(stderr, "fatal: repository sync failed\n");
        return 1;
    }

    fp = fopen(cfg.repo_token_file, "r");
    if (fp == NULL) {
        fprintf(stderr, "fatal: repository sync failed\n");
        return 2;
    }

    if (fgets(token, sizeof(token), fp) == NULL) {
        fclose(fp);
        fprintf(stderr, "fatal: repository sync failed\n");
        return 3;
    }

    fclose(fp);

    if (strlen(token) < 8) {
        fprintf(stderr, "fatal: repository sync failed\n");
        return 4;
    }

    printf("artifact-puller: metadata sync complete from %s\n", cfg.repo_host);
    return 0;
}
