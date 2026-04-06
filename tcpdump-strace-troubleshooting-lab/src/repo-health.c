#include <netdb.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

#define TARGET_HOST "repo.internal"
#define TARGET_PORT "8443"

int main(void) {
    struct addrinfo hints;
    struct addrinfo *result = NULL;
    struct addrinfo *rp = NULL;
    int sock = -1;
    char response[1024];
    ssize_t received;
    const char *request =
        "GET /health HTTP/1.1\r\n"
        "Host: repo.internal:8443\r\n"
        "Connection: close\r\n\r\n";

    memset(&hints, 0, sizeof(hints));
    hints.ai_family = AF_UNSPEC;
    hints.ai_socktype = SOCK_STREAM;

    if (getaddrinfo(TARGET_HOST, TARGET_PORT, &hints, &result) != 0) {
        fprintf(stderr, "fatal: repository health check failed\n");
        return 1;
    }

    for (rp = result; rp != NULL; rp = rp->ai_next) {
        sock = socket(rp->ai_family, rp->ai_socktype, rp->ai_protocol);
        if (sock == -1) {
            continue;
        }

        if (connect(sock, rp->ai_addr, rp->ai_addrlen) == 0) {
            break;
        }

        close(sock);
        sock = -1;
    }

    freeaddrinfo(result);

    if (sock < 0) {
        fprintf(stderr, "fatal: repository health check failed\n");
        return 2;
    }

    if (send(sock, request, strlen(request), 0) < 0) {
        close(sock);
        fprintf(stderr, "fatal: repository health check failed\n");
        return 3;
    }

    received = recv(sock, response, sizeof(response) - 1, 0);
    close(sock);
    if (received <= 0) {
        fprintf(stderr, "fatal: repository health check failed\n");
        return 4;
    }

    response[received] = '\0';
    if (strstr(response, "200") == NULL) {
        fprintf(stderr, "fatal: repository health check failed\n");
        return 5;
    }

    printf("repo-health: repository reachable\n");
    return 0;
}
