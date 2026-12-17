#include <stdio.h>
#include <string.h>
#include <sqlite3.h>

#import "backend.mh"
#import "web.mh"

@implementation Backend

+ (int)handle:(int)client
       method:(const char *)method
         path:(const char *)path
         body:(const char *)body
   bodyLength:(size_t)bodyLength {

    if (strcmp(method, "GET") == 0) {
        if (strcmp(path, "/api/hello") == 0) {
            const char *response =
                "{\"message\":\"Hello from Objective-C!\"}";

            char header[512];

            int length = snprintf(
                header, sizeof(header),
                "HTTP/1.1 200 OK\r\n"
                "Content-Type: application/json\r\n"
                "Content-Length: %zu\r\n"
                "Connection: close\r\n\r\n",
                strlen(response)
            );

            [HTTPServer sendData:header length:length client:client];
            [HTTPServer sendData:response length:strlen(response) client:client];

            return 1;
        }
    }

    if (strcmp(method, "POST") == 0) {
        if (strcmp(path, "/api/submit") == 0) {
            printf("Received POST body (%zu bytes):\n", bodyLength);
            fwrite(body, 1, bodyLength, stdout);
            printf("\n");

            const char *response =
                "{\"success\":true,\"message\":\"Data received!\"}";

            char header[512];

            int length = snprintf(
                header, sizeof(header),
                "HTTP/1.1 200 OK\r\n"
                "Content-Type: application/json\r\n"
                "Content-Length: %zu\r\n"
                "Connection: close\r\n\r\n",
                strlen(response)
            );

            [HTTPServer sendData:header length:length client:client];
            [HTTPServer sendData:response length:strlen(response) client:client];

            return 1;
        }
        if (strcmp(path, "/register") == 0) {
            const char *response =
                "{\"success\":true,\"message\":\"User registered!\"}";

            char header[512];

            int length = snprintf(
                header, sizeof(header),
                "HTTP/1.1 200 OK\r\n"
                "Content-Type: application/json\r\n"
                "Content-Length: %zu\r\n"
                "Connection: close\r\n\r\n",
                strlen(response)
            );

            [HTTPServer sendData:header length:length client:client];
            [HTTPServer sendData:response length:strlen(response) client:client];

            return 1;
        }
    }

    return 0;
}

@end
