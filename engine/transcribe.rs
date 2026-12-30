use std::io::Read;
fn main() -> Result<(), Box<dyn std::error::Error>> {
    let mut m = tinyasr::Models::load_file("en-es-it-pt.tzf", "silero_vad.onnx")?;
    m.set_threads(4);
    m.set_para_file(Some("tinypar.tpar".as_ref()))?;
    let mut t =
        tinyasr::Transcription::new(&m, &std::env::args().nth(1).unwrap_or("es".into()), 4)?;
    let mut input = std::io::stdin().lock();
    let mut buf = [0u8; 32000];
    let mut first = true;
    loop {
        let mut n = 0;
        while n < buf.len() {
            let k = input.read(&mut buf[n..])?;
            if k == 0 {
                break;
            }
            n += k;
        }
        if n == 0 {
            t.finish()
        } else {
            t.push(
                &buf[..n]
                    .chunks_exact(2)
                    .map(|p| i16::from_le_bytes([p[0], p[1]]) as f32 / 32768.)
                    .collect::<Vec<_>>(),
            )
        }
        for words in t.by_ref() {
            for w in words {
                if !first && !w.join {
                    print!(" ")
                }
                print!("{}", w.text);
                first = false;
            }
        }
        if n == 0 {
            break;
        }
    }
    println!();
    Ok(())
}
