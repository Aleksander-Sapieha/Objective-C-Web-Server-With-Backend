#include "database.mh"

#include <stdio.h>
#include <sqlite3.h>

static sqlite3 *database = NULL;

@implementation Database

+ (int)open:(const char *)path {
    if (sqlite3_open(path, &database) != SQLITE_OK) {
        fprintf(stderr, "SQLite: %s\n",
                sqlite3_errmsg(database));

        if (database)
            sqlite3_close(database);

        database = NULL;
        return -1;
    }

    sqlite3_busy_timeout(database, 5000);

    const char *sql =
        "CREATE TABLE IF NOT EXISTS users ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT,"
        "username TEXT NOT NULL,"
        "password TEXT NOT NULL"
        ");";

    return [self execute:sql];
}

+ (void)close {
    if (database) {
        sqlite3_close(database);
        database = NULL;
    }
}

+ (int)execute:(const char *)sql {
    if (!database)
        return -1;

    char *error = NULL;

    int result = sqlite3_exec(
        database, sql, NULL, NULL, &error
    );

    if (result != SQLITE_OK) {
        fprintf(stderr, "SQLite: %s\n", error);
        sqlite3_free(error);
    }

    return result;
}

+ (int)addUser:(const char *)username
       password:(const char *)password {
    if (!database)
        return -1;

    sqlite3_stmt *statement = NULL;

    const char *sql =
        "INSERT INTO users (username, password) "
        "VALUES (?, ?);";

    if (sqlite3_prepare_v2(
        database, sql, -1, &statement, NULL
    ) != SQLITE_OK) {
        return -1;
    }

    sqlite3_bind_text(
        statement, 1, username, -1, SQLITE_TRANSIENT
    );

    sqlite3_bind_text(
        statement, 2, password, -1, SQLITE_TRANSIENT
    );

    int result = sqlite3_step(statement);

    sqlite3_finalize(statement);

    return result == SQLITE_DONE ? SQLITE_OK : result;
}

+ (void)printUsers {
    if (!database)
        return;

    sqlite3_stmt *statement = NULL;

    const char *sql =
        "SELECT id, username, password FROM users;";

    if (sqlite3_prepare_v2(
        database, sql, -1, &statement, NULL
    ) != SQLITE_OK) {
        return;
    }

    while (sqlite3_step(statement) == SQLITE_ROW) {
        printf(
            "ID: %d | Username: %s\n",
            sqlite3_column_int(statement, 0),
            sqlite3_column_text(statement, 1)
        );
    }

    sqlite3_finalize(statement);
}

@end
