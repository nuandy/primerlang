use serde_json::{json, Value};
fn main() {
    let items: Vec<Value> = (0..200_000i64).map(|i| json!({"id": i, "name": format!("item{}", i), "tags": ["a", "b"], "active": i % 2 == 0})).collect();
    let text = serde_json::to_string(&Value::Array(items)).unwrap();
    let back: Value = serde_json::from_str(&text).unwrap();
    let total: i64 = back.as_array().unwrap().iter().map(|v| v["id"].as_i64().unwrap()).sum();
    println!("{} {}", text.len(), total);
}
