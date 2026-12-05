use io;
use lists;

def struct Book {
    title as string,
    year as int
};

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
