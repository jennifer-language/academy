# 0.29.0: binary formats on the json surface, protobuf by field number,
# and a streaming xml reader.
use cbor;
use encoding;
use io;
use json;
use msgpack;
use protobuf;
use xml;

# One reading, three encodings. cbor and msgpack read like json.
def reading as map of string to int init {"sensor": 7, "celsius": 21};
def js as string init json.encode(json.map($reading));
def cb as bytes init cbor.encode(cbor.map($reading));
def mp as bytes init msgpack.encode(msgpack.map($reading));
io.printf("json %d, cbor %d, msgpack %d bytes\n", len($js), len($cb), len($mp));
io.printf("cbor    %s\n", encoding.toText("hex", $cb));
io.printf("celsius %d\n", cbor.asInt(cbor.decode($cb), "/celsius"));
io.printf("sensor  %d\n", msgpack.asInt(msgpack.decode($mp), "/sensor"));

# Protocol Buffers without a schema: fields by number.
def wire as bytes init protobuf.encode([
    protobuf.varintField(1, 7),
    protobuf.sintField(2, -3),
    protobuf.stringField(3, "garage")
]);
def msg as list of protobuf.Field init protobuf.decode($wire);
io.printf(
    "protobuf %d bytes: %d %d %s\n",
    len($wire),
    protobuf.first($msg, 1).value,
    protobuf.asSint(protobuf.first($msg, 2)),
    protobuf.asString(protobuf.first($msg, 3)));

# A large XML document one element at a time, at any depth.
def r as xml.Reader init xml.reader('<log><e n="1"/><g><e n="2"/></g><e n="3"/></log>');
def ev as xml.Event init xml.nextElement($r, "e");
while ($ev.kind != "eof") {
    io.printf("e n=%s\n", xml.attr($ev.node, "n"));
    $ev = xml.nextElement($r, "e");
}
