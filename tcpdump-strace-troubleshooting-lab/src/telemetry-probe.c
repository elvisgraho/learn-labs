#include <arpa/inet.h>
#include <errno.h>
#include <netdb.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <unistd.h>

#define CONFIG_PATH "/opt/trouble-lab/exercises/05-udp/telemetry-probe.env"

struct app_config {
    char collector_host[128];
    char collector_port[32];
    char source_port[32];
    char probe_id[64];
};

static void trim(char *s) {
    size_t len = strlen(s);
    while (len > 0 && (s[len - 1] == '\n' || s[len - 1] == '\r' || s[len - 1] == ' ' || s[len - 1] == '\t')) {
        s[--len] = '\0';
    }
}

static int load_config(struct app_config *cfg) {
    FILE *fp = fopen(CONFIG_PATH, "r");
    char line[256];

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

        if (strcmp(line, "COLLECTOR_HOST") == 0) {
            snprintf(cfg->collector_host, sizeof(cfg->collector_host), "%s", eq + 1);
        } else if (strcmp(line, "COLLECTOR_PORT") == 0) {
            snprintf(cfg->collector_port, sizeof(cfg->collector_port), "%s", eq + 1);
        } else if (strcmp(line, "SOURCE_PORT") == 0) {
            snprintf(cfg->source_port, sizeof(cfg->source_port), "%s", eq + 1);
        } else if (strcmp(line, "PROBE_ID") == 0) {
            snprintf(cfg->probe_id, sizeof(cfg->probe_id), "%s", eq + 1);
        }
    }

    fclose(fp);
    return 0;
}

int main(void) {
    struct app_config cfg;
    struct addrinfo hints;
    struct addrinfo *result = NULL;
    struct addrinfo bind_hints;
    struct addrinfo *bind_result = NULL;
    int sock = -1;
    struct timeval timeout = {2, 0};
    char payload[256];
    char reply[32];
    ssize_t sent;
    ssize_t received;

    if (load_config(&cfg) != 0) {
        fprintf(stderr, "fatal: could not load runtime configuration\n");
        return 1;
    }

    memset(&hints, 0, sizeof(hints));
    hints.ai_family = AF_UNSPEC;
    hints.ai_socktype = SOCK_DGRAM;

    memset(&bind_hints, 0, sizeof(bind_hints));
    bind_hints.ai_family = AF_UNSPEC;
    bind_hints.ai_socktype = SOCK_DGRAM;
    bind_hints.ai_flags = AI_PASSIVE;

    if (getaddrinfo(NULL, cfg.source_port, &bind_hints, &bind_result) != 0) {
        fprintf(stderr, "fatal: telemetry collector unavailable\n");
        return 2;
    }

    if (getaddrinfo(cfg.collector_host, cfg.collector_port, &hints, &result) != 0) {
        freeaddrinfo(bind_result);
        fprintf(stderr, "fatal: telemetry collector unavailable\n");
        return 3;
    }

    sock = socket(result->ai_family, result->ai_socktype, result->ai_protocol);
    if (sock < 0) {
        freeaddrinfo(bind_result);
        freeaddrinfo(result);
        fprintf(stderr, "fatal: telemetry collector unavailable\n");
        return 4;
    }

    if (bind(sock, bind_result->ai_addr, bind_result->ai_addrlen) < 0) {
        freeaddrinfo(bind_result);
        freeaddrinfo(result);
        fprintf(stderr, "fatal: telemetry collector unavailable\n");
        close(sock);
        return 5;
    }

    freeaddrinfo(bind_result);

    if (connect(sock, result->ai_addr, result->ai_addrlen) < 0) {
        freeaddrinfo(result);
        fprintf(stderr, "fatal: telemetry collector unavailable\n");
        close(sock);
        return 6;
    }

    setsockopt(sock, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));

    snprintf(payload, sizeof(payload), "probe_id=%s;event=healthcheck", cfg.probe_id);
    sent = send(sock, payload, strlen(payload), 0);
    freeaddrinfo(result);
    if (sent < 0) {
        fprintf(stderr, "fatal: telemetry collector unavailable\n");
        close(sock);
        return 7;
    }

    received = recv(sock, reply, sizeof(reply) - 1, 0);
    if (received < 0) {
        fprintf(stderr, "fatal: telemetry collector unavailable\n");
        close(sock);
        return 5;
    }

    reply[received] = '\0';
    if (strcmp(reply, "ack") != 0) {
        fprintf(stderr, "fatal: telemetry collector unavailable\n");
        close(sock);
        return 6;
    }

    printf("telemetry-probe: collector reachable\n");
    close(sock);
    return 0;
}
