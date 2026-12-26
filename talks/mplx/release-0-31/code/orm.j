# pragma-jennifer-version: >=0.31.0
# orm.j - one schema, two servers: the DDL and a query for each dialect. It
# prints SQL and connects to nothing.

use io;
import "orm.j" as orm;

func books(dialect as orm.Dialect) as orm.Schema {
    def s as orm.Schema init orm.schema("books", "id", $dialect);
    $s = orm.column($s, "id", orm.ColumnKind.Int, orm.ColumnOptions{autoIncrement: true});
    $s = orm.column(
        $s,
        "isbn",
        orm.ColumnKind.String,
        orm.ColumnOptions{maxLength: 13, unique: true, exact: true});
    $s = orm.column(
        $s,
        "added",
        orm.ColumnKind.Time,
        orm.ColumnOptions{notNull: true, defaultNow: true});
    return $s;
}

for (def dialect in [orm.Dialect.Postgres, orm.Dialect.Mysql]) {
    def s as orm.Schema init books($dialect);
    io.printf("%s;\n", orm.createTable($s));
    io.printf("%s;\n\n", orm.createIndex($s, "books_added", ["added"], false));
}
