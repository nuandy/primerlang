package main

import (
	"fmt"
	"strconv"
	"strings"
)

func main() {
	seed := 42
	parts := make([]string, 0, 2000000)
	for i := 0; i < 2000000; i++ {
		seed = (seed*1103515245 + 12345) % 2147483648
		parts = append(parts, "w"+strconv.Itoa(seed%50000))
	}
	text := strings.Join(parts, " ")
	counts := map[string]int{}
	for _, w := range strings.Split(text, " ") {
		counts[w]++
	}
	most := 0
	for _, c := range counts {
		if c > most {
			most = c
		}
	}
	fmt.Println(len(counts), most)
}
