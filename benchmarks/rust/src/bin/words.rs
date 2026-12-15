use std::collections::HashMap;
fn main() {
    let mut seed: i64 = 42;
    let mut parts = Vec::new();
    for _ in 0..2_000_000 {
        seed = (seed * 1103515245 + 12345) % 2147483648;
        parts.push(format!("w{}", seed % 50000));
    }
    let text = parts.join(" ");
    let mut counts: HashMap<String, i64> = HashMap::new();
    for w in text.split(' ') { *counts.entry(w.to_string()).or_insert(0) += 1; }
    println!("{} {}", counts.len(), counts.values().max().unwrap());
}
