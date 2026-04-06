#include <arpa/inet.h>
#include <errno.h>
#include <netdb.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

#define CONFIG_PATH "/opt/trouble-lab/exercises/01-network/order-sync.env"

struct app_config {
    char backend_host[128];
    char backend_port[32];
    char client_id[64];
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

        if (strcmp(line, "BACKEND_HOST") == 0) {
            snprintf(cfg->backend_host, sizeof(cfg->backend_host), "%s", eq + 1);
        } else if (strcmp(line, "BACKEND_PORT") == 0) {
            snprintf(cfg->backend_port, sizeof(cfg->backend_port), "%s", eq + 1);
        } else if (strcmp(line, "CLIENT_ID") == 0) {
            snprintf(cfg->client_id, sizeof(cfg->client_id), "%s", eq + 1);
        }
    }

    fclose(fp);
    return 0;
}

static int connect_backend(const struct app_config *cfg) {
    struct addrinfo hints;
    struct addrinfo *result = NULL;
    struct addrinfo *rp = NULL;
    int sock = -1;
    int rc;

    memset(&hints, 0, sizeof(hints));
    hints.ai_family = AF_UNSPEC;
    hints.ai_socktype = SOCK_STREAM;

    rc = getaddrinfo(cfg->backend_host, cfg->backend_port, &hints, &result);
    if (rc != 0) {
        return -1;
    }

    for (rp = result; rp != NULL; rp = rp->ai_next) {
        sock = socket(rp->ai_family, rp->ai_socktype, rp->ai_protocol);
        if (sock == -1) {
            continue;
        }

        if (connect(sock, rp->ai_addr, rp->ai_addrlen) == 0) {
            freeaddrinfo(result);
            return sock;
        }

        close(sock);
        sock = -1;
    }

    freeaddrinfo(result);
    return -1;
}

int main(void) {
    struct app_config cfg;
    const char *body = "{\"orders\":3,\"batch\":\"nightly\"}";
    char request[1024];
    char response[1024];
    ssize_t sent;
    ssize_t received;
    int sock;

    if (load_config(&cfg) != 0) {
        fprintf(stderr, "fatal: could not load runtime configuration\n");
        return 1;
    }

    sock = connect_backend(&cfg);
    if (sock < 0) {
        fprintf(stderr, "fatal: upstream handshake failed\n");
        return 2;
    }

    snprintf(
        request,
        sizeof(request),
        "POST /ingest HTTP/1.1\r\n"
        "Host: %s:%s\r\n"
        "User-Agent: order-sync/1.4\r\n"
        "X-Client-ID: %s\r\n"
        "Content-Type: application/json\r\n"
        "Content-Length: %zu\r\n"
        "Connection: close\r\n\r\n"
        "%s",
        cfg.backend_host,
        cfg.backend_port,
        cfg.client_id,
        strlen(body),
        body
    );

    sent = send(sock, request, strlen(request), 0);
    if (sent < 0) {
        fprintf(stderr, "fatal: write failed after connect\n");
        close(sock);
        return 3;
    }

    received = recv(sock, response, sizeof(response) - 1, 0);
    if (received < 0) {
        fprintf(stderr, "fatal: upstream read failed\n");
        close(sock);
        return 4;
    }

    response[received] = '\0';
    if (strstr(response, "202") == NULL) {
        fprintf(stderr, "fatal: upstream rejected batch\n");
        close(sock);
        return 5;
    }

    printf("order-sync: batch delivered successfully\n");
    close(sock);
    return 0;
}
