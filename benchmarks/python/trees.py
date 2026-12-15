def make(d):
    return (make(d - 1), make(d - 1)) if d else None
def check(t):
    return 1 if t is None else 1 + check(t[0]) + check(t[1])
max_depth = 18
long_lived = make(max_depth)
total = 0
for depth in range(4, max_depth + 1, 2):
    for _ in range(1 << (max_depth - depth + 4)):
        total += check(make(depth))
print(total, check(long_lived))
