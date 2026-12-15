import json
items = [{"id": i, "name": f"item{i}", "tags": ["a", "b"], "active": i % 2 == 0} for i in range(200000)]
text = json.dumps(items)
back = json.loads(text)
print(len(text), sum(item["id"] for item in back))
