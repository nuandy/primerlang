use sha2::{Digest, Sha256};
fn main() {
    let mut data = Vec::new();
    for i in 0..67_108_864u64 { data.push((i % 251) as u8); }
    let d = Sha256::digest(&data);
    println!("{} {} {} {}", d[0], d[1], d[2], d[3]);
}
