# pragma-jennifer-version: >=0.31.0
# pragma-jennifer-capability: net
# api.j - webapi.attach and handlers that capture their configuration.
# Starts a server on a free loopback port, asks it twice and stops.

use httpd;
use io;
use json;
use task;
import "http.j" as http;
import "web.j" as web;
import "webapi.j" as webapi;

# listing returns a handler that holds its own copy of `items`.
func listing(items as list of string) as func(web.Context) {
    return func(ctx as web.Context) {
        webapi.sendJson($ctx, 200, json.list($items));
    };
}

def api as webapi.Api init webapi.mount(webapi.new(), 1, "/v1");
$api = webapi.get($api, "/teas", listing(["assam", "sencha"]), webapi.Spec{summary: "teas"});
$api = webapi.get($api, "/cups", listing(["mug"]), webapi.Spec{summary: "cups"});

def app as web.App init webapi.attach(web.new(), $api);
def srv as httpd.Server init httpd.listen("127.0.0.1:0");
def server as task of null init spawn {
    web.serveOn($app, $srv);
};
def base as string init "http://" + httpd.address($srv);
for (def path in ["/v1/teas", "/v1/cups"]) {
    def r as http.Response init http.get($base + $path, {});
    io.printf("%s %d %s\n", $path, $r.status, $r.body);
}
httpd.shutdown($srv);
task.wait($server);
