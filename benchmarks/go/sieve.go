package main

import "fmt"

func main() {
	const limit = 20000000
	composite := make([]byte, limit)
	count := 0
	for i := 2; i < limit; i++ {
		if composite[i] == 0 {
			count++
			for j := i * i; j < limit; j += i {
				composite[j] = 1
			}
		}
	}
	fmt.Println(count)
}
