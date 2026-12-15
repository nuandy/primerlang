import hashlib
data = bytearray()
for i in range(67108864):
    data.append(i % 251)
d = hashlib.sha256(data).digest()
print(d[0], d[1], d[2], d[3])
