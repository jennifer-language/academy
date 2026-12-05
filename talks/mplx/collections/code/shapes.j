use io;

def enum Shape {
    Circle{r as float},
    Square{side as float},
    Empty
};

func describe(s as Shape) as string {
    def text as string init "nothing";
    match ($s) {
        when Circle(c) { $text = "circle, radius {$c.r}"; }
        when Square(q) { $text = "square, side {$q.side}"; }
        when Empty {
        }
    }
    return $text;
}

for (def s in [Shape.Circle{r: 1.0}, Shape.Square{side: 2.0}, Shape.Empty]) {
    io.printf("%s\n", describe($s));
}
