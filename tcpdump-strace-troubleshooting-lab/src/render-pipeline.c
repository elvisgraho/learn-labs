#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct job_spec {
    char *template_name;
    char *user;
    char *output_path;
};

static char *dup_value(const char *raw) {
    size_t len = strlen(raw);
    while (len > 0 && (raw[len - 1] == '\n' || raw[len - 1] == '\r')) {
        len--;
    }

    char *copy = malloc(len + 1);
    if (copy == NULL) {
        return NULL;
    }

    memcpy(copy, raw, len);
    copy[len] = '\0';
    return copy;
}

static int load_job(const char *path, struct job_spec *job) {
    FILE *fp = fopen(path, "r");
    char line[256];

    if (fp == NULL) {
        perror("open job");
        return -1;
    }

    memset(job, 0, sizeof(*job));

    while (fgets(line, sizeof(line), fp) != NULL) {
        char *eq = strchr(line, '=');
        if (eq == NULL) {
            continue;
        }

        *eq = '\0';
        if (strcmp(line, "template") == 0) {
            job->template_name = dup_value(eq + 1);
        } else if (strcmp(line, "user") == 0) {
            job->user = dup_value(eq + 1);
        } else if (strcmp(line, "output") == 0) {
            job->output_path = dup_value(eq + 1);
        }
    }

    fclose(fp);
    return 0;
}

static const char *resolve_template_dir(const char *template_name) {
    if (strcmp(template_name, "monthly-summary") == 0) {
        return "/srv/render/templates/monthly-summary";
    }

    if (strcmp(template_name, "invoice") == 0) {
        return "/srv/render/templates/invoice";
    }

    return "/srv/render/templates/default";
}

static void simulate_render(const struct job_spec *job) {
    const char *dir = resolve_template_dir(job->template_name);
    printf("render-pipeline: rendering %s for %s into %s\n", dir, job->user, job->output_path);
    printf("render-pipeline: completed successfully\n");
}

int main(int argc, char **argv) {
    struct job_spec job;

    if (argc != 2) {
        fprintf(stderr, "usage: %s <job-file>\n", argv[0]);
        return 1;
    }

    if (load_job(argv[1], &job) != 0) {
        return 2;
    }

    if (job.user == NULL || job.output_path == NULL) {
        fprintf(stderr, "render-pipeline: invalid job file\n");
        return 3;
    }

    /*
     * Intentional bug for the lab:
     * missing template_name is not validated before resolve_template_dir() dereferences it.
     */
    simulate_render(&job);

    free(job.template_name);
    free(job.user);
    free(job.output_path);
    return 0;
}
