#import "database.mh"
#import "web.mh"

int main(void) {
    [Database open:"data.db"];
    [HTTPServer run];
    [Database close];
    return 0;
}
