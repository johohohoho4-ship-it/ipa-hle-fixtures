#import "SQLitePersistence.h"

#include <sqlite3.h>
#include <stdio.h>

// I3: SQLite through the C API in the app container. The first launch creates the tables and
// checks inserts, queries, a rolled back and a committed transaction and a constraint error;
// the second launch reads what the first one left. Every line starts with SQ_; no line holds an
// address, a path or a version string.

static void sq_rows(sqlite3 *db, const char *label) {
    sqlite3_stmt *stmt = NULL;
    int rc = sqlite3_prepare_v2(db, "SELECT id, name, age, score, data FROM people ORDER BY id", -1, &stmt, NULL);
    printf("SQ_QUERY %s prepare=%d columns=%d\n", label, rc, sqlite3_column_count(stmt));
    while ((rc = sqlite3_step(stmt)) == SQLITE_ROW) {
        printf("SQ_ROW %s id=%lld name=%s age=%s score=%.3f blob=", label, sqlite3_column_int64(stmt, 0),
               (const char *)sqlite3_column_text(stmt, 1),
               sqlite3_column_type(stmt, 2) == SQLITE_NULL ? "null" : (const char *)sqlite3_column_text(stmt, 2),
               sqlite3_column_double(stmt, 3));
        const unsigned char *blob = sqlite3_column_blob(stmt, 4);
        int bytes = sqlite3_column_bytes(stmt, 4);
        for (int i = 0; i < bytes; i++) {
            printf("%02x", blob[i]);
        }
        printf(" types=%d,%d,%d,%d,%d\n", sqlite3_column_type(stmt, 0), sqlite3_column_type(stmt, 1),
               sqlite3_column_type(stmt, 2), sqlite3_column_type(stmt, 3), sqlite3_column_type(stmt, 4));
    }
    printf("SQ_QUERY %s done=%d\n", label, rc);
    sqlite3_finalize(stmt);
}

static long long sq_count(sqlite3 *db) {
    sqlite3_stmt *stmt = NULL;
    long long count = -1;
    sqlite3_prepare_v2(db, "SELECT COUNT(*) FROM people", -1, &stmt, NULL);
    if (sqlite3_step(stmt) == SQLITE_ROW) {
        count = sqlite3_column_int64(stmt, 0);
    }
    sqlite3_finalize(stmt);
    return count;
}

static int sq_insert(sqlite3 *db, long long id, const char *name, int age, double score, const void *blob, int length) {
    sqlite3_stmt *stmt = NULL;
    sqlite3_prepare_v2(db, "INSERT INTO people (id, name, age, score, data) VALUES (?1, ?2, ?3, :score, ?5)", -1, &stmt, NULL);
    sqlite3_bind_int64(stmt, 1, id);
    sqlite3_bind_text(stmt, 2, name, -1, SQLITE_TRANSIENT);
    if (age < 0) {
        sqlite3_bind_null(stmt, 3);
    } else {
        sqlite3_bind_int(stmt, 3, age);
    }
    sqlite3_bind_double(stmt, sqlite3_bind_parameter_index(stmt, ":score"), score);
    sqlite3_bind_blob(stmt, 5, blob, length, SQLITE_TRANSIENT);
    int rc = sqlite3_step(stmt);
    sqlite3_finalize(stmt);
    return rc;
}

static void sq_first_launch(sqlite3 *db) {
    char *error = NULL;
    int rc = sqlite3_exec(db, "CREATE TABLE people (id INTEGER PRIMARY KEY, name TEXT NOT NULL, age INTEGER, "
                              "score REAL, data BLOB); CREATE TABLE meta (key TEXT PRIMARY KEY, value INTEGER)",
                          NULL, NULL, &error);
    printf("SQ_CREATE rc=%d error=%s\n", rc, error ? error : "none");
    sqlite3_free(error);
    printf("SQ_INSERT rc=%d,%d,%d rowid=%lld changes=%d total=%d\n",
           sq_insert(db, 1, "Ada", 36, 9.5, "\x01\x02", 2), sq_insert(db, 2, "Grace", 45, 8.25, "", 0),
           sq_insert(db, 3, "Linus", -1, 7.0, "\xff", 1), sqlite3_last_insert_rowid(db), sqlite3_changes(db),
           sqlite3_total_changes(db));
    sq_rows(db, "first");

    sqlite3_stmt *stmt = NULL;
    sqlite3_prepare_v2(db, "SELECT COUNT(*), SUM(age), AVG(score), MAX(name) FROM people", -1, &stmt, NULL);
    sqlite3_step(stmt);
    printf("SQ_AGGREGATE count=%lld sum=%lld avg=%.4f max=%s\n", sqlite3_column_int64(stmt, 0),
           sqlite3_column_int64(stmt, 1), sqlite3_column_double(stmt, 2), (const char *)sqlite3_column_text(stmt, 3));
    sqlite3_finalize(stmt);

    rc = sqlite3_exec(db, "BEGIN", NULL, NULL, NULL);
    int inside = sq_insert(db, 4, "Temp", 1, 1.0, "", 0);
    sqlite3_exec(db, "UPDATE people SET age = 99 WHERE id = 1", NULL, NULL, NULL);
    printf("SQ_ROLLBACK begin=%d insert=%d autocommit=%d inside=%lld\n", rc, inside, sqlite3_get_autocommit(db),
           sq_count(db));
    rc = sqlite3_exec(db, "ROLLBACK", NULL, NULL, NULL);
    printf("SQ_ROLLBACK rc=%d autocommit=%d after=%lld\n", rc, sqlite3_get_autocommit(db), sq_count(db));

    sqlite3_exec(db, "BEGIN", NULL, NULL, NULL);
    sq_insert(db, 4, "Barbara", 51, 6.5, "\x10\x20\x30", 3);
    rc = sqlite3_exec(db, "COMMIT", NULL, NULL, NULL);
    printf("SQ_COMMIT rc=%d count=%lld\n", rc, sq_count(db));

    rc = sq_insert(db, 1, "Duplicate", 1, 1.0, "", 0);
    printf("SQ_ERROR rc=%d code=%d extended=%d message=%s\n", rc, sqlite3_errcode(db), sqlite3_extended_errcode(db),
           sqlite3_errmsg(db));
    rc = sqlite3_exec(db, "INSERT INTO meta (key, value) VALUES ('launches', 1)", NULL, NULL, NULL);
    printf("SQ_META rc=%d launches=1\n", rc);
    sq_rows(db, "committed");
}

static void sq_second_launch(sqlite3 *db) {
    sqlite3_stmt *stmt = NULL;
    sqlite3_prepare_v2(db, "SELECT value FROM meta WHERE key = 'launches'", -1, &stmt, NULL);
    long long launches = sqlite3_step(stmt) == SQLITE_ROW ? sqlite3_column_int64(stmt, 0) : -1;
    sqlite3_finalize(stmt);
    int rc = sqlite3_exec(db, "UPDATE meta SET value = value + 1 WHERE key = 'launches'", NULL, NULL, NULL);
    printf("SQ_REOPEN launches=%lld update=%d count=%lld\n", launches, rc, sq_count(db));
    sq_rows(db, "reopened");
}

NSString *SQMeasure(void) {
    NSString *directory = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *path = [directory stringByAppendingPathComponent:@"fixture.sqlite"];
    BOOL existed = [NSFileManager.defaultManager fileExistsAtPath:path];
    sqlite3 *db = NULL;
    int rc = sqlite3_open_v2(path.fileSystemRepresentation, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, NULL);
    printf("SQ_OPEN rc=%d existed=%d\n", rc, existed);
    if (existed) {
        sq_second_launch(db);
    } else {
        sq_first_launch(db);
    }
    rc = sqlite3_close(db);
    printf("SQ_CLOSE rc=%d\n", rc);
    printf("SQ_DONE %s\n", existed ? "read" : "write");
    return existed ? @"SQ_READ" : @"SQ_WRITE";
}
