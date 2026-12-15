enum Tree { Node(Box<Tree>, Box<Tree>), Leaf }
fn make(d: u32) -> Tree { if d == 0 { Tree::Leaf } else { Tree::Node(Box::new(make(d - 1)), Box::new(make(d - 1))) } }
fn check(t: &Tree) -> i64 { match t { Tree::Node(l, r) => 1 + check(l) + check(r), Tree::Leaf => 1 } }
fn main() {
    let max_depth = std::hint::black_box(18u32);
    let long_lived = make(max_depth);
    let mut total = 0;
    let mut depth = 4;
    while depth <= max_depth {
        for _ in 0..(1u64 << (max_depth - depth + 4)) { total += check(&make(depth)); }
        depth += 2;
    }
    println!("{} {}", total, check(&long_lived));
}
