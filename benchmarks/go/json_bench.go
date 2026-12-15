package main

import (
	"encoding/json"
	"fmt"
)

func main() {
	items := make([]any, 0, 200000)
	for i := 0; i < 200000; i++ {
		items = append(items, map[string]any{"id": i, "name": fmt.Sprintf("item%d", i), "tags": []any{"a", "b"}, "active": i%2 == 0})
	}
	text, _ := json.Marshal(items)
	var back []map[string]any
	json.Unmarshal(text, &back)
	total := 0
	for _, it := range back {
		total += int(it["id"].(float64))
	}
	fmt.Println(len(text), total)
}
