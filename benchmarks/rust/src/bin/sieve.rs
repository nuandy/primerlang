fn main() {
    let limit = std::hint::black_box(20_000_000usize);
    let mut composite = vec![0u8; limit];
    let mut count = 0;
    for i in 2..limit {
        if composite[i] == 0 {
            count += 1;
            let mut j = i * i;
            while j < limit { composite[j] = 1; j += i; }
        }
    }
    println!("{}", count);
}
