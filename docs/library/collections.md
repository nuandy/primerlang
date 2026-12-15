# Module `collections`

Extra collections: a double-ended queue (`Deque<T>`), a binary min-heap (`Heap<T>`), and a map kept in
the order of its keys (`OrderedMap<K, V>`).

```
import primer.collections

var dq = collections.deque<Integer>()
dq.push_back(2)
dq.push_front(1)
dq.pop_front()    // 1

var pq = collections.heap<Integer>()
pq.push(30)
pq.push(10)
pq.push(20)
pq.pop()          // 10
```

Nothing here touches the outside world.

Its functions use no effects.

Types: `Deque`, `Heap`, `OrderedMap`

Functions: `deque`, `heap`, `heap_from`, `ordered_map`

## Types

### record `Deque`

```
record Deque<T>
    front: List<T>
    back: List<T>
end
```

A queue with two ends: items can be pushed and popped at both the front and the back in O(1)
amortized time. Backed by two lists (`front` holds the front elements in reverse order so its
last item is the front of the deque; `back` holds the back elements in order).

#### `length`

```
function length<T>(self: Deque<T>) returns Integer
```

How many items are in the deque.

#### `is_empty`

```
function is_empty<T>(self: Deque<T>) returns Boolean
```

True if the deque holds no items.

#### `push_front`

```
function push_front<T>(change self: Deque<T>, move item: T)
```

Adds an item to the front of the deque in O(1) time.

#### `push_back`

```
function push_back<T>(change self: Deque<T>, move item: T)
```

Adds an item to the back of the deque in O(1) time.

#### `pop_front`

```
function pop_front<T>(change self: Deque<T>) returns T?
```

Removes and returns the front item, or `nothing` if empty. O(1) amortized, zero element copies.

#### `pop_back`

```
function pop_back<T>(change self: Deque<T>) returns T?
```

Removes and returns the back item, or `nothing` if empty. O(1) amortized, zero element copies.

#### `first`

```
function first<T>(self: Deque<T>) returns T?
```

A copy of the front item without removing it, or `nothing` if empty.

#### `last`

```
function last<T>(self: Deque<T>) returns T?
```

A copy of the back item without removing it, or `nothing` if empty.

#### `at`

```
function at<T>(self: Deque<T>, index: Integer) returns T?
```

A copy of the item at `index` (counting from 0 at the front), or `nothing` if out of range.

#### `clear`

```
function clear<T>(change self: Deque<T>)
```

Removes every item from the deque.

#### `to_list`

```
function to_list<T>(self: Deque<T>) returns List<T>
```

Every item of the deque from front to back, as a list.

### record `Heap`

```
record Heap<T>
    where T is Comparable
    items: List<T>
end
```

A priority queue that always yields the smallest item first.

#### `length`

```
function length<T>(self: Heap<T>) returns Integer
    where T is Comparable
```

How many items are in the heap.

#### `is_empty`

```
function is_empty<T>(self: Heap<T>) returns Boolean
    where T is Comparable
```

True if the heap holds no items.

#### `push`

```
function push<T>(change self: Heap<T>, move item: T)
    where T is Comparable
```

Inserts an item into the heap in O(log n) time.

#### `peek`

```
function peek<T>(self: Heap<T>) returns T?
    where T is Comparable
```

A copy of the smallest item without removing it, or `nothing` if empty.

#### `pop`

```
function pop<T>(change self: Heap<T>) returns T?
    where T is Comparable
```

Removes and returns the smallest item in O(log n) time, or `nothing` if empty.

#### `clear`

```
function clear<T>(change self: Heap<T>)
    where T is Comparable
```

Removes every item from the heap.

#### `to_sorted_list`

```
function to_sorted_list<T>(self: Heap<T>) returns List<T>
    where T is Comparable
```

Every item in ascending order, without changing the heap.

### record `OrderedMap`

```
record OrderedMap<K, V>
    where K is Comparable
    stored_keys: List<K>
    stored_values: List<V>
end
```

A map kept in ascending order of its keys. Lookups and range bounds use binary search (O(log n)).

#### `length`

```
function length<K, V>(self: OrderedMap<K, V>) returns Integer
    where K is Comparable
```

How many entries are in the ordered map.

#### `is_empty`

```
function is_empty<K, V>(self: OrderedMap<K, V>) returns Boolean
    where K is Comparable
```

True if the ordered map holds no entries.

#### `has`

```
function has<K, V>(self: OrderedMap<K, V>, key: K) returns Boolean
    where K is Comparable
```

True if `key` is present in the ordered map. O(log n).

#### `get`

```
function get<K, V>(self: OrderedMap<K, V>, key: K) returns V?
    where K is Comparable
```

A copy of the value stored under `key`, or `nothing` if absent. O(log n).

#### `set`

```
function set<K, V>(change self: OrderedMap<K, V>, move key: K, move value: V)
    where K is Comparable
```

Stores `value` under `key`, replacing any existing value while preserving ascending key order.

#### `remove`

```
function remove<K, V>(change self: OrderedMap<K, V>, key: K) returns V?
    where K is Comparable
```

Removes `key` and returns its value, or `nothing` if absent.

#### `first_key`

```
function first_key<K, V>(self: OrderedMap<K, V>) returns K?
    where K is Comparable
```

The smallest key in the map, or `nothing` if empty.

#### `last_key`

```
function last_key<K, V>(self: OrderedMap<K, V>) returns K?
    where K is Comparable
```

The largest key in the map, or `nothing` if empty.

#### `keys`

```
function keys<K, V>(self: OrderedMap<K, V>) returns List<K>
    where K is Comparable
```

All keys in ascending order.

#### `values`

```
function values<K, V>(self: OrderedMap<K, V>) returns List<V>
    where K is Comparable
```

All values in ascending key order.

#### `range_keys`

```
function range_keys<K, V>(self: OrderedMap<K, V>, from: K, to: K) returns List<K>
    where K is Comparable
```

All keys `k` with `from <= k` and `k <= to`, in ascending order. O(log n + count).

#### `clear`

```
function clear<K, V>(change self: OrderedMap<K, V>)
    where K is Comparable
```

Removes every entry from the ordered map.

## Functions

### `deque`

```
function deque<T>() returns Deque<T>
```

Makes an empty double-ended queue.

### `heap`

```
function heap<T>() returns Heap<T>
    where T is Comparable
```

Makes an empty min-heap.

### `heap_from`

```
function heap_from<T>(items: List<T>) returns Heap<T>
    where T is Comparable
```

Builds a min-heap from a list in O(n) time.

### `ordered_map`

```
function ordered_map<K, V>() returns OrderedMap<K, V>
    where K is Comparable
```

Makes an empty map kept in key order.
