# Learns the same as ./check_layers did, with PyTorch, and compares every number.
#
#     python check/layers_against_torch.py ./check_layers 200 1
import collections, json, subprocess, sys
import torch

torch.set_default_dtype(torch.float64)
lines = subprocess.run(sys.argv[1:4], capture_output=True, text=True, check=True).stdout.splitlines()
furthest, compared, wrong = 0.0, 0, 0
ways = collections.Counter()


def compare(ours, theirs):
    global furthest, compared, wrong
    ours, theirs = torch.tensor(ours), theirs.detach().flatten()
    assert ours.shape == theirs.shape
    apart = ((ours - theirs).abs() / (1 + theirs.abs())).max().item()
    furthest, compared = max(furthest, apart), compared + ours.numel()
    wrong += apart > 1e-9


for line in lines:
    run = json.loads(line)
    sizes, layers = run["sizes"], len(run["sizes"]) - 1
    weights = [torch.tensor(run["before"][i]).reshape(sizes[i], sizes[i + 1]).requires_grad_() for i in range(layers)]
    biases = [torch.tensor(run["before"][layers + i]).requires_grad_() for i in range(layers)]
    way = run["way"]
    ways[way] += 1
    if way == "momentum":
        learner = torch.optim.SGD(weights + biases, lr=run["rate"], momentum=0.9)
    else:
        learner = getattr(torch.optim, way)(weights + biases, lr=run["rate"])

    def scores(x):
        for i in range(layers):
            x = x @ weights[i] + biases[i]
            x = torch.relu(x) if i + 1 < layers else x
        return x

    for asked, labels, off in zip(run["questions"], run["labels"], run["wrong"]):
        x = torch.tensor(asked).reshape(-1, sizes[0])
        loss = torch.nn.functional.cross_entropy(scores(x), torch.tensor(labels))
        learner.zero_grad()
        loss.backward()
        learner.step()
        compare([off], loss)
    for ours, theirs in zip(run["after"], weights + biases):
        compare(ours, theirs)
    compare(run["scores"], scores(x))
print(f"{len(lines)} networks, {compared} numbers compared, {wrong} wrong, furthest apart {furthest:.1e}")
print(", ".join(f"{way} {count}" for way, count in sorted(ways.items())))
