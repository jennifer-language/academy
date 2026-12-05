---
theme: grimoire
ratio: 16:9
transition: fade
---

# Lists, maps, heaps and friends

Which box for which data: list, map, struct, enum, heap, ring buffer,
channel, string and bytes, with what each is good and bad at.

December 2026, by [@mplx](https://github.com/mplx).\
Based on **Jennifer 0.29.0**

<!-- notes:
Every program keeps data in some kind of box, and choosing the box is half the
design. This talk walks through the boxes Jennifer gives you, one at a time:
what each one is for, a small program that uses it, and where it hurts. At the
end there is one table to keep: "I need this, so I use that". You need to know
variables, loops and functions; nothing else.
-->

---

## The toolbox

| Box | Holds | Reach it by |
| --- | --- | --- |
| `list of T` | items in order | position, `$xs[0]` |
| `map of K to V` | values under keys | key, `$m["kiwi"]` |
| `struct` | named fields, fixed shape | field, `$b.year` |
| `enum` | one of several shapes | `match` |
| `heap.Heap` | items by priority | the smallest key |
| ring buffer | the last N strings | oldest to newest |
| `channel of T` | items between tasks | `send` / `recv` |
| `string` / `bytes` | text / raw data | slices, `$s[0..3]` |

<!-- notes:
Here is the whole toolbox on one slide. Lists, maps, structs, enums, strings and
bytes are part of the language itself: no import needed. The heap and the
channel are libraries you switch on with use, and the ring buffer is a bundled
module you import. The last column is the important one: how you get at the
data decides which box fits.
-->

---

## First: every box is a value

```jennifer
use io;

def a as list of int init [1, 2, 3];
def b as list of int init $a;
$b[] = 4;
io.printf("a has %d, b has %d\n", len($a), len($b));
```

```text
a has 3, b has 4
```

<!-- notes:
One rule holds for every box in this talk except the channel: assignment
copies. After def b init a, the two lists are separate, and adding to b leaves
a alone. The same happens when you pass a list to a function. That makes
programs easy to reason about, because nothing changes behind your back. It
also means a function that changes a collection must return it.
-->

---

## List: things in order

```jennifer
use io;
use lists;

def todo as list of string init ["milk", "bread"];
$todo[] = "eggs";
io.printf("first: %s, last: %s\n", $todo[0], $todo[len($todo) - 1]);
io.printf("eggs on it: %t\n", lists.contains($todo, "eggs"));
for (def item in $todo) {
    io.printf("- %s\n", $item);
}
```

<!-- notes:
A list keeps its items in the order you put them in. You reach an item by its
position, starting at zero, and add one at the end with the square-bracket
append. A for loop walks it from first to last. Every item has the same type:
a list of string holds only strings. This is the box to reach for first; most
data starts its life as a list.
-->

---

## List: good at, bad at

| Good at | Bad at |
| --- | --- |
| keeping order | finding an item: `contains` looks at every one |
| reading position `i` | inserting at the front: everything moves |
| appending at the end | removing from the middle |
| walking all items | items of different types |

Sorting: `lists.sort`, `lists.sortBy($xs, keyFn)`.

<!-- notes:
A list is fast for what it was made for: appending at the end, reading by
position and walking through everything. It is slow at searching. lists
contains compares the item with every element, so asking "is it in there?"
inside a loop over another list gets slow quickly. When you keep asking that
question, you want a map, which is next.
-->

---

## Map: values under keys

```jennifer
use io;
use maps;

def stock as map of string to int init {"apples": 3, "pears": 0};
$stock["plums"] = 12;
io.printf("plums: %d\n", $stock["plums"]);
if (not maps.has($stock, "kiwis")) {
    io.printf("no kiwis\n");
}
for (def fruit in $stock) {
    io.printf("%s %d\n", $fruit, $stock[$fruit]);
}
```

<!-- notes:
A map stores each value under a key, here a fruit name. Reading by key is fast,
however big the map is. Reading a key that is not there is an error, not a
quiet empty value, so ask maps has first when a key may be missing. A for loop
over a map gives you the keys, in the order they were first added: Jennifer's
maps remember their insertion order.
-->

---

## Map as a set

```jennifer
use io;
use lists;
use maps;

def tags as list of string init lists.unique(["go", "j", "go", "lua"]);
def mine as map of string to bool init {"j": true, "go": true};
def yours as map of string to bool init {"j": true, "rust": true};
io.printf("%v\n", $tags);
io.printf("both: %v\n", maps.keys(maps.intersect($mine, $yours)));
io.printf("either: %v\n", maps.keys(maps.merge($mine, $yours)));
```

```text
["go", "j", "lua"]
both: ["j"]
either: ["j", "go", "rust"]
```

<!-- notes:
There is no separate set type: a map of key to bool is the set. Membership is
maps has, union is maps merge, intersection is maps intersect, new in 0.29.0.
To drop duplicates from a list while keeping its order, use lists unique, also
new in 0.29.0. Good at: fast membership. Bad at: order beyond insertion order,
and the bool values carry no information.
-->

---

## Struct: a record with names

```jennifer excerpt
def struct Book {
    title as string,
    year as int
};

def b as Book init Book{title: "Dune", year: 1965};
io.printf("%s, %d\n", $b.title, $b.year);
```

- Fixed fields, each with its own type
- A typo in a field name fails before the program runs
- Not a map: you cannot add a field at run time

<!-- notes:
A struct groups a few values that belong together, each under a name and with
its own type: a book has a title, which is a string, and a year, which is an
int. Unlike a map, the fields are fixed when you write the program, so a
misspelled field is caught before anything runs. Use a struct whenever you know
the shape of your data in advance.
-->

---

## List of struct: a small table

```jennifer excerpt
func yearOf(b as Book) as int {
    return $b.year;
}

def books as list of Book init [
    Book{title: "Dune", year: 1965},
    Book{title: "Emma", year: 1815},
    Book{title: "Beloved", year: 1987}
];
for (def b in lists.sortBy($books, yearOf)) {
    io.printf("%d %s\n", $b.year, $b.title);
}
```

<!-- notes:
Put structs in a list and you have a table: one struct per row, one field per
column. lists sortBy takes a function that picks the sort key from each row,
so this prints Emma from 1815 first, then Dune, then Beloved.
This is the most common shape of real data, from a CSV file to a database
result. When you look rows up by an id again and again, keep a map of id to
struct beside it, or instead of it.
-->

---

## Enum: one of several shapes

```jennifer excerpt
def enum Shape { Circle{r as float}, Square{side as float}, Empty };

func describe(s as Shape) as string {
    def text as string init "nothing";
    match ($s) {
        when Circle(c) { $text = "circle, radius {$c.r}"; }
        when Square(q) { $text = "square, side {$q.side}"; }
        when Empty { }
    }
    return $text;
}
```

<!-- notes:
An enum is for a value that is one of a few different kinds, each with its own
fields: a shape is a circle with a radius, or a square with a side, or empty.
match looks at which kind it is and gives you that kind's fields. It must
handle every kind, so adding a new shape later shows you every place that
needs to learn about it. A list of Shape can hold all three kinds.
-->

---

## Heap: the most urgent first

```jennifer excerpt
def q as heap.Heap init heap.new(priorityOf);
$q = heap.push($q, Job{priority: 2, name: "tax return"});
$q = heap.push($q, Job{priority: 1, name: "fix the roof"});
$q = heap.push($q, Job{priority: 3, name: "feed the cat"});
while (heap.size($q) > 0) {
    def j as Job init heap.peek($q);
    io.printf("%d %s\n", $j.priority, $j.name);
    $q = heap.pop($q);
}
```

```text
1 fix the roof
2 tax return
3 feed the cat
```

<!-- notes:
A heap, from use heap, hands out the item with the smallest key first, whatever
order things went in. You tell it the key with a function, just as with
sortBy. peek reads the top item and pop returns the heap without it, so read
before you pop. Like a list, a heap is a value: push and pop give you a new
heap, which you store back into the variable.
-->

---

## Heap: good at, bad at

| Good at | Bad at |
| --- | --- |
| adding while taking out, in key order | finding or removing one particular item |
| "largest first": `heap.newWith(fn, heap.Options{order: "max"})` | walking all items in order without taking them out |
| ties: equal keys leave in arrival order | |

All the data first, then everything in order? Sort a list once.

<!-- notes:
A heap shines when work keeps arriving while you keep taking out the most
urgent item: a job queue, a scheduler, the shortest path in a map. Adding and
taking out both stay fast, even with millions of items. If you have all the
data up front and only need it sorted once, a sorted list is simpler. And a
heap cannot find one particular item; keep a map beside it for that.
-->

---

## Ring buffer: the last N

```jennifer
use io;
import "ringbuffer.j" as ringbuffer;

def log as ringbuffer.RingBuffer init ringbuffer.new(3);
for (def line in ["start", "load", "save", "quit"]) {
    $log = ringbuffer.push($log, $line);
}
io.printf("%v\n", ringbuffer.toList($log));
io.printf("oldest: %s, full: %t\n", ringbuffer.first($log), ringbuffer.isFull($log));
```

```text
["load", "save", "quit"]
oldest: load, full: true
```

<!-- notes:
A ring buffer has a fixed size and forgets the oldest item when a new one
arrives: perfect for the last hundred log lines or the last ten readings of a
sensor. It is a bundled module, imported rather than used, and it holds
strings only. Read the oldest with first, remove it with pop: the same pattern
as the heap's peek and pop.
-->

---

## Channel: between tasks

```jennifer excerpt
def results as channel of int init channel.make(10);
for (def n in 1..4) {
    $workers[] = spawn {
        channel.send($results, $n * $n);
    };
}
...
while (channel.size($results) > 0) {
    $total = $total + channel.recv($results);
}
```

```text
3 results waiting
total: 14
```

<!-- notes:
A channel is the one box that is not a value. It is a pipe between tasks: one
task sends, another receives, and every copy of the channel is the same pipe.
That is the point, because tasks started with spawn get copies of everything
else. make takes the capacity, how many values may wait; size says how many
wait right now. The full program is pipeline.j in the code folder.
-->

---

## Channel: good at, bad at

| Good at | Bad at |
| --- | --- |
| handing results from tasks to the main program | storing data: you cannot look inside |
| a work queue several tasks take from | reading item `i` or searching |
| waiting: `recv` blocks until a value arrives | order between several senders |

A channel moves data; a list or a map keeps it.

<!-- notes:
Use a channel to move values between tasks, never as a place to keep them. You
can only take the next value out; there is no reading by position and no
search. Values from several tasks arrive in whatever order they finish. When
the work is done, receive everything into a list or a map and carry on with
the boxes from the first half of the talk.
-->

---

## String and bytes

```jennifer
use io;
use encoding;

def word as string init "Grüße";
io.printf("%d characters, %d bytes\n", len($word), encoding.lenBytes($word));
io.printf("first three: %s\n", $word[0..3]);
def raw as bytes init encoding.encode("utf-8", $word);
io.printf("%d bytes, the first is %d\n", len($raw), $raw[0]);
```

```text
5 characters, 7 bytes
first three: Grü
7 bytes, the first is 71
```

<!-- notes:
A string is a sequence of characters, and slicing and len count characters, so
an umlaut is one. bytes is a sequence of raw numbers from 0 to 255: a file, an
image, a network packet. Text becomes bytes only through an encoding, here
UTF-8, where the umlaut and the sharp s take two bytes each. Use string for
text and bytes for everything else.
-->

---

## How many?

| Box | Count with |
| --- | --- |
| string, list, map, bytes | `len($x)` |
| a JSON (TOML, YAML, ...) document node | `json.length($doc, "/items")` |
| heap, ring buffer, channel | `heap.size($h)`, `ringbuffer.size($rb)`, `channel.size($ch)` |
| ring buffer, channel limit | `ringbuffer.capacity($rb)`, `channel.capacity($ch)` |

<!-- notes:
Counting follows one rule. len is part of the language and counts the
language's own boxes. A document library counts the children of a node with
length. A container from a library counts what it holds right now with size,
and capacity is its limit. Learn the rule once and you can guess the name in
any library.
-->

---

## Choosing

| I need to ... | Use |
| --- | --- |
| keep things in order, walk them | list |
| look things up by name or id | map |
| ask "have I seen this?" | map of key to bool |
| describe one thing with named parts | struct |
| keep many such things | list of struct (plus a map by id) |
| handle different kinds of things | enum + `match` |
| always take the most urgent next | heap |
| remember only the last N | ring buffer |
| pass results between tasks | channel |

<!-- notes:
This is the slide to keep. Start from what you need to do with the data, not
from the data itself: the same list of customers might live in a list for
printing, in a map for looking up by id, and in a heap for handling the most
urgent first. It is normal for a program to keep the same data in two boxes,
each serving one question.
-->

---

## Mistakes beginners make

- Changing a copy and expecting the original to change: return it
- `lists.contains` inside a loop over a big list: build a map first
- Reading a missing map key: check `maps.has`
- `heap.peek` without `heap.pop`: the loop never ends
- Keeping data in a channel: receive it into a list
- Counting bytes with `len` on a string: `encoding.lenBytes`

<!-- notes:
Each of these comes from treating one box like another. A copy is not the
original. A list is not an index. A map does not invent missing keys. A heap
only shrinks when you pop it. A channel is a pipe, not a shelf. And a string
counts characters, not bytes. If a program is slow or surprising, ask first
whether the data sits in the right box.
-->

---

## Where to go next

- The language reference: [docs.jennifer-lang.dev](https://docs.jennifer-lang.dev/)
- Every program from these slides is in the code folder
- More talks: the [Jennifer Academy](https://academy.jennifer-lang.dev/)

Based on Jennifer 0.29.0, December 2026.

<!-- notes:
The library pages in the documentation list every function of lists, maps,
heap, channel and the ring buffer module, with their errors and limits. The
code folder of this talk has every program as a complete file you can run with
jennifer run. Try changing the data in each one, and then try the same task
with a different box to feel the difference.
-->
