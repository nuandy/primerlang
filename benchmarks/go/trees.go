package main

import "fmt"

type Tree struct{ left, right *Tree }

func make_(d int) *Tree {
	if d == 0 {
		return &Tree{}
	}
	return &Tree{make_(d - 1), make_(d - 1)}
}

func (t *Tree) check() int {
	if t.left == nil {
		return 1
	}
	return 1 + t.left.check() + t.right.check()
}

func main() {
	const maxDepth = 18
	longLived := make_(maxDepth)
	total := 0
	for depth := 4; depth <= maxDepth; depth += 2 {
		for i := 0; i < 1<<(maxDepth-depth+4); i++ {
			total += make_(depth).check()
		}
	}
	fmt.Println(total, longLived.check())
}
