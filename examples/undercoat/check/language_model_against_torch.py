"""Compares the language model with the same one in PyTorch: how wrong each is, step by step, and every weight
after five steps of learning. Any difference above a tiny one is reported.

    primer build examples/undercoat/check_language_model.primer -o /tmp/check_language_model
    python3 examples/undercoat/check/language_model_against_torch.py /tmp/check_language_model 40
"""
import json, struct, subprocess, sys, tempfile
import torch
import torch.nn.functional as F
torch.set_default_dtype(torch.float64)

TEXT = "the quick brown fox jumps over the lazy dog, and the dog sleeps on until the fox comes back again."

def load(path):
    data = open(path, "rb").read()
    first, head, rest = data.split(b"\n", 2)
    assert first == b"primer language model 1"
    head = json.loads(head)
    s, n = head["sizes"], len(head["alphabet"])
    w = s["width"]
    shapes = [[n, w], [s["span"], w]]
    for _ in range(s["layers"]):
        shapes += [[w], [w], [w, w], [w, w], [w, w], [w, w], [w], [w], [w, 4 * w], [4 * w], [4 * w, w], [w]]
    shapes += [[w], [w], [w, n]]
    numbers, tables = torch.tensor(struct.unpack(f"<{len(rest) // 8}d", rest)), []
    for shape in shapes:
        size = torch.Size(shape).numel()
        tables.append(numbers[:size].reshape(shape).clone().requires_grad_())
        numbers = numbers[size:]
    assert numbers.numel() == 0
    return head, tables

def scores(tables, s, x):
    b, t = x.shape
    w, h = s["width"], s["heads"]
    rows = tables[0][x] + tables[1][:t]
    for i in range(s["layers"]):
        p = tables[2 + 12 * i:14 + 12 * i]
        y = F.layer_norm(rows, [w], p[0], p[1])
        q, k, v = ((y @ p[j]).view(b, t, h, w // h).transpose(1, 2) for j in (2, 3, 4))
        y = F.scaled_dot_product_attention(q, k, v, is_causal=True)
        rows = rows + y.transpose(1, 2).reshape(b, t, w) @ p[5]
        y = F.layer_norm(rows, [w], p[6], p[7])
        rows = rows + F.relu(y @ p[8] + p[9]) @ p[10] + p[11]
    return F.layer_norm(rows, [w], tables[-3], tables[-2]) @ tables[-1]

worst = compared = 0
for seed in range(1, int(sys.argv[2]) + 1):
    with tempfile.TemporaryDirectory() as folder:
        said = subprocess.run([sys.argv[1], folder, str(seed)], capture_output=True, text=True).stdout.split("\n")
        try:
            starts, wrongs = json.loads(said[0]), [float(x) for x in said[1:7]]
        except ValueError:
            sys.exit(f"model {seed} said: {said}")
        head, tables = load(folder + "/before.bin")
        _, after = load(folder + "/after.bin")
    s = head["sizes"]
    text = [head["alphabet"].index(c) for c in TEXT]
    x = torch.tensor([text[a:a + s["span"]] for a in starts])
    y = torch.tensor([text[a + 1:a + 1 + s["span"]] for a in starts])
    learner = torch.optim.AdamW(tables, lr=0.01, weight_decay=0.01, eps=1e-8)
    for step in range(6):
        loss = F.cross_entropy(scores(tables, s, x).flatten(0, 1), y.flatten())
        off = abs(loss.item() - wrongs[step])
        worst = max(worst, off)
        if off > 1e-7:
            sys.exit(f"model {seed} {s}, step {step}: {wrongs[step]} here, and {loss.item()} in PyTorch")
        if step < 5:
            learner.zero_grad(); loss.backward(); learner.step()
    for place, (a, b) in enumerate(zip(after, tables)):
        off = (a - b).abs().max().item()
        compared += a.numel()
        worst = max(worst, off)
        if off > 1e-6:
            sys.exit(f"model {seed} {s}: table {place} is off by {off}")
print(f"{sys.argv[2]} models, {compared:,} weights compared after 5 steps: 0 wrong, the largest difference {worst:.1e}")
