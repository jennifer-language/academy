# 0.30.0: a scalar json.Value, protobuf values as exact text, and float32
# writes that round as IEEE 754 does.
use binary;
use convert;
use io;
use json;
use protobuf;

# A function typed json.Value can return a scalar as well as a container.
func setting(raw as string) as json.Value {
    if ($raw == "auto") {
        return json.map({"mode": "auto"});
    }
    return json.scalar(convert.toInt($raw));
}
io.printf("%s %s\n", json.encode(setting("auto")), json.encode(setting("42")));

# Values Jennifer cannot hold as int or float, read as exact text.
def wire as bytes init protobuf.encode([
    protobuf.fixed64Field(1, -1),
    protobuf.fixed64Field(2, 0x7ff8000000000000),
    protobuf.floatField(3, 0.1)
]);
def msg as list of protobuf.Field init protobuf.decode($wire);
try {
    protobuf.asUint64(protobuf.first($msg, 1));
} catch (e) {
    io.printf("%s: %s\n", $e.kind, $e.message);
}
io.printf("uint64 %s\n", protobuf.asText("fixed64", protobuf.first($msg, 1)));
io.printf("double %s\n", protobuf.asText("double", protobuf.first($msg, 2)));
io.printf(
    "float  %s (as float64: %v)\n",
    protobuf.asText("float", protobuf.first($msg, 3)),
    protobuf.asFloat(protobuf.first($msg, 3)));

# FLT_MAX as C prints it rounds to the largest float32; only overflow throws.
io.printf("%d bytes\n", len(binary.fromFloat("le", 3.4028235e38, 4)));
try {
    binary.fromFloat("le", 3.5e38, 4);
} catch (e) {
    io.printf("%s: %s\n", $e.kind, $e.message);
}
