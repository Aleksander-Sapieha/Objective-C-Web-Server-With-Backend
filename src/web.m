#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <unistd.h>
#include <signal.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#include "web.mh"
#import "backend.mh"

@implementation HTTPServer

+ (int)sendData:(const void *)data length:(size_t)length client:(int)client {
    const char *ptr = data;
    size_t sent = 0;

    while (sent < length) {
        ssize_t n = send(client, ptr + sent, length - sent, 0);

        if (n <= 0)
            return -1;

        sent += n;
    }

    return 0;
}

+ (const char *)mimeType:(const char *)path {
    const char *ext = strrchr(path, '.');

    if (!ext) return "application/octet-stream";

    if (!strcasecmp(ext, ".html") || !strcasecmp(ext, ".htm"))
        return "text/html; charset=utf-8";
    if (!strcasecmp(ext, ".css"))
        return "text/css; charset=utf-8";
    if (!strcasecmp(ext, ".js"))
        return "application/javascript";
    if (!strcasecmp(ext, ".json"))
        return "application/json";
    if (!strcasecmp(ext, ".txt"))
        return "text/plain; charset=utf-8";
    if (!strcasecmp(ext, ".png"))
        return "image/png";
    if (!strcasecmp(ext, ".jpg") || !strcasecmp(ext, ".jpeg"))
        return "image/jpeg";
    if (!strcasecmp(ext, ".gif"))
        return "image/gif";
    if (!strcasecmp(ext, ".svg"))
        return "image/svg+xml";
    if (!strcasecmp(ext, ".ico"))
        return "image/x-icon";
    if (!strcasecmp(ext, ".webp"))
        return "image/webp";
    if (!strcasecmp(ext, ".pdf"))
        return "application/pdf";

    return "application/octet-stream";
}

+ (void)sendError:(int)status message:(const char *)message client:(int)client {
    char body[512];

    int bodyLength = snprintf(
        body, sizeof(body),
        "<!DOCTYPE html><html><body><h1>%d %s</h1></body></html>",
        status, message
    );

    char header[1024];

    int headerLength = snprintf(
        header, sizeof(header),
        "HTTP/1.1 %d %s\r\n"
        "Content-Type: text/html; charset=utf-8\r\n"
        "Content-Length: %d\r\n"
        "Connection: close\r\n\r\n",
        status, message, bodyLength
    );

        [self sendData:header length:headerLength client:client];
        [self sendData:body length:bodyLength client:client];
    }

+ (void)handleClient:(int)client root:(int)root {
    char headers[MAX_HEADER_SIZE + 1] = {0};
    size_t headerLength = 0;

    // Read until the end of the HTTP headers.
    while (headerLength < MAX_HEADER_SIZE) {
        ssize_t n = recv(client, headers + headerLength, 1, 0);

        if (n <= 0)
            return;

        headerLength++;

        if (headerLength >= 4 &&
            memcmp(headers + headerLength - 4, "\r\n\r\n", 4) == 0)
            break;
    }

    if (headerLength < 4 ||
        memcmp(headers + headerLength - 4, "\r\n\r\n", 4) != 0) {
        [self sendError:400 message:"Bad Request" client:client];
        return;
    }

    headers[headerLength - 4] = '\0';

    char method[16] = {0};
    char path[2048] = {0};

    char *lineEnd = strstr(headers, "\r\n");

    if (!lineEnd) {
        [self sendError:400 message:"Bad Request" client:client];
        return;
    }

    *lineEnd = '\0';

    if (sscanf(headers, "%15s %2047s", method, path) != 2) {
        [self sendError:400 message:"Bad Request" client:client];
        return;
    }

    size_t bodyLength = 0;

    char *saveptr;
    char *line = strtok_r(lineEnd + 2, "\r\n", &saveptr);

    while (line) {
        if (!strncasecmp(line, "Content-Length:", 15)) {
            char *value = line + 15;

            while (*value == ' ' || *value == '\t')
                value++;

            char *end;
            unsigned long long parsed = strtoull(value, &end, 10);

            while (*end == ' ' || *end == '\t')
                end++;

            if (end == value || *end != '\0' ||
                parsed > MAX_BODY_SIZE) {
                [self sendError:400 message:"Bad Request" client:client];
                return;
            }

            bodyLength = (size_t)parsed;
        }

        if (!strncasecmp(line, "Transfer-Encoding:", 18)) {
            [self sendError:501 message:"Not Implemented" client:client];
            return;
        }

        line = strtok_r(NULL, "\r\n", &saveptr);
    }

    char *body = malloc(bodyLength + 1);

    if (!body) {
        [self sendError:500 message:"Internal Server Error" client:client];
        return;
    }

    size_t receivedBody = 0;

    while (receivedBody < bodyLength) {
        ssize_t n = recv(
            client,
            body + receivedBody,
            bodyLength - receivedBody,
            0
        );

        if (n <= 0) {
            free(body);
            return;
        }

        receivedBody += (size_t)n;
    }

    body[bodyLength] = '\0';

    // Remove query string.
    char *query = strchr(path, '?');
    if (query)
        *query = '\0';

    // Backend routing.
    if (!strcmp(method, "GET") || !strcmp(method, "POST")) {
        if (!strncmp(path, "/api/", 5)) {
            int handled = [Backend handle:client
                                   method:method
                                     path:path
                                     body:body
                               bodyLength:bodyLength];

            free(body);

            if (!handled)
                [self sendError:404 message:"Not Found" client:client];

            return;
        }
    } else {
        free(body);
        [self sendError:405 message:"Method Not Allowed" client:client];
        return;
    }

    free(body);


    if (strchr(path, '\\') || strchr(path, '%')) {
        [self sendError:400 message:"Bad Request" client:client];
        return;
    }

    char relative[2048];

    const char *filename = path + 1;
    size_t pathLength = strlen(path);

    if (pathLength == 1 || path[pathLength - 1] == '/') {
        if (snprintf(relative, sizeof(relative), "%sindex.html",
                     filename) >= sizeof(relative)) {
            [self sendError:400 message:"Bad Request" client:client];
            return;
        }
    } else {
        if (snprintf(relative, sizeof(relative), "%s",
                     filename) >= sizeof(relative)) {
            [self sendError:400 message:"Bad Request" client:client];
            return;
        }
    }

    char *fileSaveptr;
    char *component = strtok_r(relative, "/", &fileSaveptr);

    int current = dup(root);

    if (current < 0)
        return;

    while (component) {
        if (!strcmp(component, ".") || !strcmp(component, "..") ||
            !*component) {
            close(current);
            [self sendError:400 message:"Bad Request" client:client];
            return;
        }

        char *next = strtok_r(NULL, "/", &fileSaveptr);

        int flags = O_RDONLY | O_NOFOLLOW;

        if (next)
            flags |= O_DIRECTORY;

        int fd = openat(current, component, flags);
        close(current);

        if (fd < 0) {
            [self sendError:404 message:"Not Found" client:client];
            return;
        }

        current = fd;
        component = next;
    }

    struct stat info;

    if (fstat(current, &info) < 0 || !S_ISREG(info.st_mode)) {
        close(current);
        [self sendError:404 message:"Not Found" client:client];
        return;
    }

    char header[1024];

    int responseHeaderLength = snprintf(
        header, sizeof(header),
        "HTTP/1.1 200 OK\r\n"
        "Content-Type: %s\r\n"
        "Content-Length: %lld\r\n"
        "Connection: close\r\n\r\n",
        [self mimeType:relative],
        (long long)info.st_size
    );

    if (responseHeaderLength <= 0 ||
        [self sendData:header length:responseHeaderLength client:client] < 0) {
        close(current);
        return;
    }

    // Stream the file instead of loading the entire file into memory.
    char buffer[8192];
    ssize_t n;

    while ((n = read(current, buffer, sizeof(buffer))) > 0) {
        if ([self sendData:buffer length:n client:client] < 0)
            break;
    }

    close(current);
}

+ (void)run {
    signal(SIGPIPE, SIG_IGN);

    int root = open(WEB_ROOT, O_RDONLY | O_DIRECTORY);

    if (root < 0) {
        perror("Opening web root");
        return;
    }

    int server = socket(AF_INET, SOCK_STREAM, 0);

    if (server < 0) {
        perror("socket");
        close(root);
        return;
    }

    int reuse = 1;
    setsockopt(server, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));

    struct sockaddr_in address = {0};

    address.sin_family = AF_INET;
    address.sin_port = htons(PORT);
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);

    if (bind(server, (struct sockaddr *)&address, sizeof(address)) < 0) {
        perror("bind");
        close(server);
        close(root);
        return;
    }

    if (listen(server, 10) < 0) {
        perror("listen");
        close(server);
        close(root);
        return;
    }

    printf("Objective-C server running at http://localhost:%d\n", PORT);
    printf("Serving files from ./%s/\n", WEB_ROOT);

    while (1) {
        int client = accept(server, NULL, NULL);

        if (client < 0)
            continue;

        [self handleClient:client root:root];
        close(client);
    }

    close(server);
    close(root);
}

@end