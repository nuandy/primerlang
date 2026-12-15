limit = 20000000
composite = bytearray(limit)
count = 0
for i in range(2, limit):
    if composite[i] == 0:
        count += 1
        j = i * i
        while j < limit:
            composite[j] = 1
            j += i
print(count)
