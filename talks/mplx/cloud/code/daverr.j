# pragma-jennifer-version: >=0.31.0

use encoding;
use io;
use os;
import "webdav.j" as webdav;

def const FILE as string init "/Backups/2026/11/notes.txt";

func attempt(cArg as webdav.Client, what as string) {
    def data as bytes init encoding.encode("utf-8", "v2\n");
    def o as webdav.PutOptions;
    try {
        match ($what) {
            when "stale" {
                $o.ifMatch = "\"0bad\"";
                webdav.put($cArg, FILE, $data, $o);
            }
            when "new" {
                $o.onlyIfNew = true;
                webdav.put($cArg, FILE, $data, $o);
            }
            when "missing" { webdav.get($cArg, "/nope.txt"); }
            when "parent" { webdav.put($cArg, "/no/dir/a.txt", $data); }
            when "mkdir" { webdav.mkdir($cArg, "/Backups"); }
            else { webdav.readDir($cArg, "/"); }
        }
        io.printf("%s: ok\n", $what);
    } catch (e) {
        if ($e.kind != "webdav") {
            throw $e;
        }
        def w as webdav.WebdavError init $e;
        io.printf("%s: %d %s %s\n", $what, $w.status, $w.method, $w.path);
    }
}

def c as webdav.Client init webdav.connect(os.getEnv("DAV_URL"));
$c = webdav.withBasicAuth($c, os.getEnv("DAV_USER"), os.getEnv("DAV_PASSWORD"));
for (def w in ["stale", "new", "missing", "parent", "mkdir"]) {
    attempt($c, $w);
}
attempt(webdav.withBasicAuth($c, "alice", "wrong"), "auth");
