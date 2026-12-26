# pragma-jennifer-version: >=0.31.0
# gantt.j - a schedule as an SVG file, plan.svg.

use io;
use time;
import "plot.j" as plot;

func day(text as string) as float {
    return time.unix(time.parse($text, "%Y-%m-%d")) * 1.0;
}

def tasks as list of plot.Task init [
    plot.Task{
        id: "api",
        name: "API",
        section: "Build",
        start: day("2027-01-04"),
        end: day("2027-01-15"),
        done: 0.6,
        milestone: false,
        after: [],
        color: ""
    },
    plot.Task{
        id: "ui",
        name: "Web pages",
        section: "Build",
        start: day("2027-01-11"),
        end: day("2027-01-22"),
        done: 0.2,
        milestone: false,
        after: [],
        color: ""
    },
    plot.Task{
        id: "test",
        name: "Load test",
        section: "Ship",
        start: day("2027-01-22"),
        end: day("2027-01-27"),
        done: 0.0,
        milestone: false,
        after: ["api", "ui"],
        color: ""
    },
    plot.Task{
        id: "go",
        name: "Release",
        section: "Ship",
        start: day("2027-01-29"),
        end: day("2027-01-29"),
        done: 0.0,
        milestone: true,
        after: ["test"],
        color: ""
    }
];
plot.writeFile(
    "plan.svg",
    plot.gantt($tasks, plot.Options{title: "Shop 2.0", width: 900, height: 320}));
io.printf("wrote plan.svg\n");
