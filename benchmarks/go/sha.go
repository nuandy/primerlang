package main

import (
	"crypto/sha256"
	"fmt"
)

func main() {
	data := make([]byte, 0, 67108864)
	for i := 0; i < 67108864; i++ {
		data = append(data, byte(i%251))
	}
	d := sha256.Sum256(data)
	fmt.Println(d[0], d[1], d[2], d[3])
}
