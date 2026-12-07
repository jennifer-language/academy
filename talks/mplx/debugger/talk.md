---
theme: meridian
mode: dark
ratio: 16:9
transition: slide
---

# Debugging with jennifer debug

![Jennifer](jennifer-logo.png)

`jennifer debug`: stop a running program, look inside, step on.
Four small programs, four real bugs.

December 2026, by [@mplx](https://github.com/mplx).\
Based on **Jennifer 0.29.0**

<!-- notes:
Jennifer 0.29.0 brings a terminal debugger. This talk goes through it from
the first prompt to the last limit: breakpoints by line and by function,
stepping, the stack, local variables and expressions, a spawned task that
stops, and stopping where an error is thrown. Every session on these slides
is real output from the 0.29.0 release binary, run against the four programs
in the code folder, each with one bug to find.
-->

---

## Starting a session

```text
$ jennifer debug peak.j
jennifer debug: peak.j (type help for the commands;
  continue runs it, step stops at its first statement)
(debug) print $week
the program has not started: continue runs it, step stops at
  its first statement
(debug) continue
warmest: day 4, 18 degrees
program exited with status 0
```

- The prompt comes **before** the program runs: set breakpoints first
- `jennifer debug prog.j a b`: arguments after the file go to the program
- The program keeps stdin, stdout and stderr; the session uses `/dev/tty`

<!-- notes:
The long lines are wrapped here. Nothing runs until you say continue, which
runs to the first breakpoint, or step, which stops at the first statement.
Before that, only breakpoint commands work; print, locals, stack and the
others answer that the program has not started. Because the debugger talks
to the terminal itself, io.readLine in the program still reads your pipe or
file, exactly as under jennifer run.
-->

---

## The commands

| Command | Effect | Command | Effect |
| --- | --- | --- | --- |
| `break LOC` (`b`) | set a breakpoint | `print EXPR` (`p`) | evaluate in the frame |
| `delete N\|all` (`d`) | remove one or all | `locals` | the frame's variables |
| `breakpoints` (`info`) | list them and catch | `stack` (`bt`) | the task's frames |
| `catch [KIND...\|off]` | stop on a throw | `frame N` | select a frame |
| `continue` (`c`) | run to the next stop | `list` (`l`) | 11 lines of source |
| `step` (`s`) | next statement, into calls | `tasks` | the program's tasks |
| `next` (`n`) | next statement, over calls | `help` (`h`) | this list |
| `finish` | until the function returns | `quit` (`q`) | end session and program |

<!-- notes:
That is the whole command set, with the short forms. The left column moves
the program, the right column looks at it. A line starting with a hash is a
comment, which matters for scripted sessions later. The prompt has the
REPL's line editor and history. An empty line does nothing, so a stray
Enter never resumes the program by accident.
-->

---

## Where a breakpoint goes

| `LOC` | Example | Stops at |
| --- | --- | --- |
| `LINE` | `break 6` | that line of the program's file |
| `FILE:LINE` | `break util.j:3` | a line in another file |
| `FUNC` | `break addLine` | the function's first statement, every call |
| `STEM.FUNC` | `break util.shout` | a module function |

- No statement on the line: `breakpoint 1 at peak.j:10:5 (line 9 has no statement)`
- A module not loaded yet: `breakpoint 1 pending: util.shout`
- Refused: `no function "nosuch" in the program`, a line past the end

<!-- notes:
A file is matched by its trailing path components, so util.j or lib/util.j
both work, and a bundled module is written with its sys prefix, as
`<sys>/web.j`. A breakpoint in a module that has not been
imported yet is pending and resolves when the module loads. There are no
conditional breakpoints and no hit counts; a breakpoint stops every time its
statement runs, every loop round included.
-->

---

## A bug: the warmest day

```jennifer excerpt
func warmest(temps as list of int) {
    def best as int init 0;
    for (def i in 1..len($temps) - 1) {
        if ($temps[$i] > $temps[$best]) {
            $best = $i;
        }
    }
    return $best;
}
```

Week `[12, 15, 14, 18, 16, 17, 21]` gives `warmest: day 4, 18 degrees`.

<!-- notes:
peak.j, lines 3 to 11, looks for the index of the largest temperature; the
program then prints its day number. It says day 4, 18 degrees, but the last
day had 21. Ranges in Jennifer exclude their end, so the minus one in the
loop bound is one too many. We pretend not to know that and let the
debugger show it, without touching the code.
-->

---

## Finding it with a breakpoint

```text
(debug) break 5
breakpoint 1 at peak.j:5:5
(debug) continue
[task 1] breakpoint 1: warmest at peak.j:5:5
    5 |     for (def i in 1..len($temps) - 1) {
(debug) print 1..len($temps) - 1
[1, 2, 3, 4, 5]
(debug) print $temps[6]
21
```

<!-- notes:
A breakpoint on the loop line stops once, at the loop statement, before its
first round. print evaluates the range itself: index 6, the warm Sunday,
never comes. Every stop shows the task, the reason, the function with its
position, and the source line it is about to run. continue then runs the
program to its end and the wrong answer.
-->

---

## step, next, finish

| Command | Stops at |
| --- | --- |
| `step` | the task's next statement, inside a called function |
| `next` | the next statement in this function or a caller; a breakpoint inside a call still stops |
| `finish` | the next statement in a caller; refused in the outermost frame |
| `continue` | the next breakpoint, catch or Ctrl-C |

Every stop is **before** the statement runs.

<!-- notes:
The rule behind all four: a task stops at the start of a statement, before
it runs, so the line shown is the one about to execute. next does not skip
breakpoints: a breakpoint inside a called function still stops there. finish
in the top level or a spawn body, where there is no caller, answers that the
task is in its outermost frame and suggests continue.
-->

---

## A bug: a wrong total

```jennifer excerpt
func addLine(sum as int, l as Line) {
    def total as int init $sum + $l.qty * $l.cents;
    if ($l.qty >= 10) {
        $total = $total * 90 // 100;
    }
    return $total;
}
```

`invoiceTotal` loops over the lines: `$sum = addLine($sum, $l);`

<!-- notes:
invoice.j, lines 9 to 15; above them a struct Line with item, quantity and
price in cents, below them invoiceTotal and an order of 3 pens at 250, 10 reams of paper at 400
with a ten percent bulk discount, and 1 stapler at 1200. The right total is
5550 cents. The program prints 5475. The discount is the suspect, but which
part of it goes wrong?
-->

---

## Stepping in from the start

```text
(debug) step
[task 1] <top level> at invoice.j:25:1
(debug) next
[task 1] <top level> at invoice.j:30:1
(debug) step
[task 1] invoiceTotal at invoice.j:18:5
...
[task 1] addLine at invoice.j:10:5
(debug) stack
*#0  addLine at invoice.j:10:5
 #1  invoiceTotal at invoice.j:20:9
 #2  <top level> at invoice.j:30:1
```

<!-- notes:
step before the program starts stops at its first statement, here the order
list. A struct definition and a function are not statements that run. next
goes over the list, step goes into invoiceTotal. Three more steps, left out
at the dots, reach addLine through the loop; the source lines of the stops
are trimmed. stack lists the frames innermost first, the star marks the
selected one.
-->

---

## A breakpoint in the discount

```text
(debug) break 12
breakpoint 1 at invoice.j:12:9
(debug) continue
[task 1] breakpoint 1: addLine at invoice.j:12:9
   12 |         $total = $total * 90 // 100;
(debug) locals
$sum as int = 750
$l as Line = Line{item: "paper", qty: 10, cents: 400}
$total as int = 4750
(debug) print $sum + $l.qty * $l.cents * 90 // 100
4350
```

<!-- notes:
Line 12 only runs for the paper, so the first stop is the interesting one.
locals shows parameters and locals with their declared types. total already
holds the pens, so ten percent comes off them too: 4750 discounted gives
4275, where discounting the paper alone gives the right 4350. break addLine
would stop at line 10 on every call instead.
-->

---

## Frames and moved values

```text
(debug) frame 1
#1  invoiceTotal at invoice.j:20:9
(debug) locals
$lines as list of Line = [Line{item: "pens", ...}, ...]
$sum as int = <moved>
$l as Line = Line{item: "paper", qty: 10, cents: 400}
(debug) finish
[task 1] invoiceTotal at invoice.j:20:9
(debug) print $sum
4275
```

<!-- notes:
The same session, the lines list shortened. frame 1 selects the caller for
print, locals and list. There sum shows as moved: sum equals addLine of sum
handed its value on without a copy, so while addLine runs it is not the
caller's, and print of it answers that it has been moved. finish runs
addLine to its end; at the loop's next round the sum is the wrong 4275.
-->

---

## print: look, never touch

```text
(debug) print {"qty": $l.qty, "line": $l.qty * $l.cents}
{"qty": 10, "line": 4000}
(debug) print addLine(0, $l)
error: print does not call addLine(): it calls only
  side-effect-free library functions, ...
(debug) print $total = 0
error: print takes an expression, not a statement ...
(debug) print math.rand()
error: print does not call math.rand(): ...
```

- Allowed: operators, literals, fields, indexes, and the pure functions of
  `strings`, `lists`, `maps`, `math`, `json`, `regex`, ... that the program `use`s
- Refused: assignments, user and module functions, `io`, `fs`, `task`,
  `spawn`, random numbers, callbacks

<!-- notes:
A separate session at line 12; the errors are cut short. print can never
change what the program does next, so there is no assignment and no call of
your own functions, which could write globals. Library calls are limited to
those that only compute from their arguments, and only from libraries the
program itself imports: invoice.j has no use strings, so strings.upper is
refused there too. Values longer than 4096 bytes are cut.
-->

---

## A bug in a spawned task

```jennifer excerpt
while ($start < len($data)) {
    def part as list of int init $data[$start..$start + CHUNK - 1];
    $jobs[] = spawn {
        return sumPart($part);
    };
    $start = $start + CHUNK;
}
```

`$data` holds 1 to 12, `CHUNK` is 4. It prints `sum of 1..12: 54`, not 78.

<!-- notes:
chunks.j, lines 20 to 26. It splits the numbers 1 to 12 into chunks of four,
CHUNK is a constant, and sums each chunk in its own task with sumPart, a
plain loop. A waitAll adds the results. The answer is 24 short, which is 4
plus 8 plus 12. The slice end is exclusive, so minus one drops the last
number of every chunk. Let us catch a task at work.
-->

---

## A stopped task

```text
(debug) break sumPart
breakpoint 1 at sumPart, chunks.j:7:5
(debug) continue
[task 4] breakpoint 1: sumPart at chunks.j:7:5
(debug) tasks
  task 1  running  chunks.j:28:1  (main)
  task 2  waiting  chunks.j:7:5  (spawned at chunks.j:22:15)
  task 3  waiting  chunks.j:7:5  (spawned at chunks.j:22:15)
* task 4  paused   chunks.j:7:5  (spawned at chunks.j:22:15)
(debug) locals
$part as list of int = [9, 10, 11]
```

<!-- notes:
Which task hits the breakpoint first varies from run to run; here it was
task 4, the third chunk. Its part has three numbers, 12 is missing. The main
task keeps running and sits in waitAll on line 28. Tasks 2 and 3 reached the
breakpoint too and wait their turn. Trimmed: the source line, and a stack
command, which shows sumPart above a frame named spawn in angle brackets,
the spawn body on line 23.
-->

---

## What a task sees

| Rule | Effect |
| --- | --- |
| A breakpoint pauses one task | the others keep running |
| One task at the prompt | a second waits, stops when the first resumes |
| `step` / `next` / `finish` | follow the stopped task only; a `spawn` is not entered |
| `print` in a spawned task | 0.29.0: only what its code reads (`$data`, `CHUNK` undefined); 0.30.0: every global |

```text
(debug) print $start..$start + CHUNK - 1
[0, 1, 2]
```

<!-- notes:
The last row is what 0.29.0 showed in task 4: undefined variable data,
undefined name CHUNK, because a task copies only the variables its code
reads. The main task does see them. From 0.30.0 a task under the debugger
copies every global and local, so print finds them there too. So the range is checked
from a breakpoint on line 21 in the main task, a scripted session: three
indexes, not four. There is no pause-all command; Ctrl-C stops the next
statement that any task reaches.
-->

---

## catch: stop where it throws

```text
(debug) catch
catch: stop where any error is thrown
(debug) continue
[task 1] error thrown, kind "convert": convert.toInt: "" is
  not a valid integer
  in parsePorts at ports.j:8:9
    8 |         $ports[] = convert.toInt(strings.trim($field));
(debug) locals
$text as string = "80, 443, 8080, 8443 ,9090,"
$ports as list of int = [80, 443, 8080, 8443, 9090]
$field as string = ""
```

`catch convert` or `catch value limit` stops on those kinds only.

<!-- notes:
ports.j parses a port list inside a try whose catch prints only bad port
list. catch stops even though the error is caught later, at the statement
that threw, after the error arose and before any frame unwinds, so the
locals are still there. The trailing comma left an empty field. The error
line is wrapped here. catch off turns it off again.
-->

---

## Scripted sessions and the end

```text
$ jennifer debug --commands catch.txt ports.j
(debug) # stop where convert.toInt throws, show the field
(debug) catch convert
...
session ended; the program did not finish
```

| Situation | Exit status |
| --- | --- |
| the program ran to its end | the program's own (1 on an uncaught error) |
| `quit` or end of file while it runs | 1 |
| `quit` before it starts | 0 |
| no terminal and no `--commands` | 2, refused |

<!-- notes:
With commands from a file, each is echoed after the prompt and the session
goes to standard error; the end of the file means quit. That is how to use
it in CI or from a pipe. Ctrl-C while the program runs stops it at the next
statement any task reaches; a second Ctrl-C before any task stopped ends the
process.
-->

---

## What it does not do

| Not available | Instead |
| --- | --- |
| `jennifer-tiny debug` | `jennifer` or `jennifer-tiny-dev` (no Ctrl-C pause there) |
| `jennifer debug -` (program on stdin) | a file: the session shows its source |
| changing a variable | edit the code, run again |
| conditional breakpoints, hit counts | a breakpoint inside an `if` you add |
| stepping into a spawned task | a breakpoint in its body or function |

<!-- notes:
jennifer-tiny answers that debug is a development feature, not available in
the constrained build. jennifer-tiny-dev, the TinyGo build for CI, has the
debugger, with signals left at their defaults, so Ctrl-C there ends the
program instead of pausing it. Module flags work as for run: sysmoddir,
dash capital I and vendor.
-->

---

## Debugger, profiler or tests?

| Question | Tool |
| --- | --- |
| Why is this value wrong? | `jennifer debug` |
| Where does a thrown error come from? | `jennifer debug` with `catch` |
| Why is it slow, what does it copy? | `jennifer profile`, `--allocs` |
| Where is a long run spending its time? | `jennifer profile --sample` |
| Does it stay fixed? | `jennifer test`, a test that fails first |

<!-- notes:
The debugger answers questions about state at one moment. Time and copies
are the profiler's job, and since 0.29.0 the sampling profiler costs a
running program only a few percent. Once the debugger has found a bug, write
the test that fails on it, then fix the code: the session is gone when you
quit, the test stays and guards the fix.
-->

---

## Read more

- The debugger: `docs/technical/cli_debug.md`
- Every subcommand: `docs/technical/cli.md`, `man jennifer`
- The profiler and tests: two more talks in the
  [Jennifer Academy](https://academy.jennifer-lang.dev/)
- Language: [jennifer-lang.dev](https://jennifer-lang.dev/)

Based on Jennifer 0.29.0, December 2026.

<!-- notes:
The reference page in the technical documentation has every command, the
exact rules for locations, which library functions print may call, and how
tasks are numbered and shown. The four programs and the command file of the
scripted session are in the code folder of this talk; each has its bug left
in, so you can find it yourself.
-->
