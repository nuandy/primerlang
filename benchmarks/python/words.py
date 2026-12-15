seed = 42
parts = []
for _ in range(2000000):
    seed = (seed * 1103515245 + 12345) % 2147483648
    parts.append(f"w{seed % 50000}")
text = " ".join(parts)
counts = {}
for w in text.split(" "):
    counts[w] = counts.get(w, 0) + 1
print(len(counts), max(counts.values()))
