# pragma-jennifer-version: >=0.31.0
# pragma-jennifer-capability: net
# refused.j - what 0.31.0 refuses before anything is sent or read.

use fs;
use io;
import "dotenv.j" as dotenv;
import "redis.j" as redis;
import "rest.j" as rest;
import "transport.j" as transport;

func attempt(what as string, step as func()) {
    try {
        $step();
    } catch (e) {
        io.printf("%s\n  %s: %s\n", $what, $e.kind, $e.message);
    }
}

fs.writeString("shop.env", "SHOP_KEY=placeholder\n");
fs.chmod("shop.env", 0o644);
attempt("dotenv", func() {
    dotenv.read("shop.env");
});
attempt("redis", func() {
    redis.connect(redis.Options{
        host: "redis.example",
        port: 6379,
        security: transport.Security.None,
        user: "",
        password: "placeholder",
        db: 0
    });
});
attempt("rest", func() {
    def c as rest.Client init rest.client("http://api.example");
    $c = rest.withHeader($c, "Authorization", "Bearer placeholder");
    rest.get($c, "/orders", {});
});
fs.remove("shop.env");
