# migrate.j - bring the schema up to date; run once per deploy, before the app
# usage: jennifer run migrate.j [--status]
# pragma-jennifer-capability: sql

use sql;
use os;
use io;
import "args.j" as args;
import "sqlmigrate.j" as mig;
import "./src/store.j" as store;

def p as args.Parser init args.parser("migrate", "bring the schema up to date");
$p = args.boolFlag($p, "status", "", "list the migrations, apply none");
def a as args.Result init args.parse($p, os.ARGS);
if ($a.done) { io.printf("%s\n", $a.helpText); exit 0; }

def conn as sql.Connection init sql.open("postgres", os.getEnv("SHOP_DB_DSN"));
defer sql.close($conn);

if (args.asBool($a, "status")) {
    for (def m in mig.migrationStatus($conn, store.MIGRATIONS)) {
        def mark as string init "pending";
        if ($m.applied) {
            $mark = "applied";
        }
        io.printf("%s %s %s\n", $m.version, $mark, $m.description);
    }
    exit 0;
}

# migrate holds a per-database advisory lock for the whole run, so two
# deploys that start together run each migration once; the second waits.
def n as int init mig.migrate($conn, store.MIGRATIONS);
io.printf("applied %d migration(s)\n", $n);
