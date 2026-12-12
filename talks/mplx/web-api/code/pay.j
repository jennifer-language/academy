# pay.j - stands in for the payment provider: a signed "payment succeeded"
# usage: SHOP_PAY_SECRET=... jennifer run pay.j ORDER [--tamper]
# pragma-jennifer-capability: net

use os;
use io;
use time;
use convert;
import "args.j" as args;
import "http.j" as http;
import "webhook.j" as webhook;

def const BASE as string init "http://127.0.0.1:18480/";
def p as args.Parser init args.parser("pay", "send a signed payment webhook");
$p = args.positional($p, "order", "the order id");
$p = args.boolFlag($p, "tamper", "", "change the body after signing");
def a as args.Result init args.parse($p, os.ARGS);
if ($a.done) { io.printf("%s\n", $a.helpText); exit 0; }
def order as int init convert.toInt(args.asString($a, "order"));
def body as string init "\{\"order\": {$order}, \"status\": \"succeeded\"\}";
def now as int init time.unix(time.now());
def sig as string init webhook.stripeSign(os.getEnv("SHOP_PAY_SECRET"), $body, $now);
if (args.asBool($a, "tamper")) {
    $body = "\{\"order\": {$order + 1}, \"status\": \"succeeded\"\}";
}
def r as http.Response init http.send("POST",
    BASE + "v1/hooks/payments",
    {"Content-Type": "application/json", "Payment-Signature": $sig},
    $body, http.Options{timeoutMs: 5000, maxBytes: 65536});
io.printf("%d %s\n", $r.status, $r.body);
