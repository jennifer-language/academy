# pragma-jennifer-version: >=0.31.0
# libraries.j - small additions to maps, lists, math, strings, kv and os.

use io;
use kv;
use lists;
use maps;
use math;
use os;
use strings;

def stock as map of string to int init {"tea": 4};
io.printf("%d %d\n", maps.get($stock, "tea", 0), maps.get($stock, "rice", 0));
io.printf("%a\n", lists.runs([1, 1, 2, 3, 3, 3]));
io.printf("%d\n", math.powInt(3, 39));
try {
    math.powInt(3, 40);
} catch (e) {
    io.printf("%s: %s\n", $e.kind, $e.message);
}

# One letter, or a letter and a combining accent: equal once normalized.
def composed as string init "caf\u00e9";
def split as string init "cafe\u0301";
io.printf("%t %t\n", $composed == $split, $composed == strings.normalize("nfc", $split));

# Two keys change in one step, or neither does.
def shop as kv.Store init kv.open();
kv.set($shop, "list", "tea,rice", 0);
def after as map of string to string init kv.update(
    $shop,
    ["list", "count"],
    func(cur as map of string to string) as kv.Update {
        def items as string init maps.get($cur, "list", "") + ",milk";
        def n as int init len(strings.split($items, ","));
        return kv.Update{set: {"list": $items, "count": "{$n}"}};
    });
io.printf("%a\n", $after);

os.setEnv("SHOP_PORT", "8080");
os.setEnv("SHOP_HOST", "localhost");
io.printf("%a\n", os.listEnv("SHOP_"));
