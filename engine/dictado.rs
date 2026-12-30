use std::{
    io::{Read, Write},
    os::unix::net::{UnixListener, UnixStream},
    time::Duration,
};
use tinyasr::{Models, Transcription};
type Result<T> = std::result::Result<T, Box<dyn std::error::Error>>;

fn process(m: &Models, mut stream: UnixStream) -> Result<()> {
    stream.set_read_timeout(Some(Duration::from_secs(10)))?;
    stream.set_write_timeout(Some(Duration::from_secs(5)))?;
    let mut t = Transcription::new(m, "es", 4)?;
    let vocab = std::fs::read_to_string("../vocabulario.txt").unwrap_or_default();
    let phrases: Vec<_> = vocab
        .lines()
        .map(str::trim)
        .filter(|s| !s.is_empty() && !s.starts_with('#') && !s.contains("=>") && s.len() <= 150)
        .take(64)
        .collect();
    t.set_context_phrases(&phrases, 1.3);
    let mut buf = [0u8; 2560]; // 80 ms PCM
    let mut notified = false;
    let mut text = String::new();
    loop {
        let mut n = 0;
        while n < buf.len() {
            let k = stream.read(&mut buf[n..])?;
            if k == 0 {
                break;
            }
            n += k;
        }
        if n > 0 {
            let pcm: Vec<_> = buf[..n]
                .chunks_exact(2)
                .map(|p| i16::from_le_bytes([p[0], p[1]]) as f32 / 32768.)
                .collect();
            t.push(&pcm);
            if !notified && n == buf.len() && t.four_seconds_quiet() {
                // Ask the recorder to stop. Drain until EOF before sending text.
                stream.write_all(&[0])?;
                notified = true;
            }
        }
        if n < buf.len() {
            t.finish();
        }
        for words in t.by_ref() {
            for w in words {
                if !text.is_empty() && !w.join {
                    text.push(' ');
                }
                text.push_str(&w.text);
            }
        }
        if n < buf.len() {
            break;
        }
    }
    stream.write_all(text.as_bytes())?;
    Ok(())
}
fn main() -> Result<()> {
    let path = std::env::args().nth(1).unwrap();
    let listener = UnixListener::bind(&path)?;
    let mut m = Models::load_file("en-es-it-pt.tzf", "silero_vad.onnx")?;
    m.set_threads(std::env::args().nth(2).unwrap().parse()?);
    m.set_para_file(Some("tinypar.tpar".as_ref()))?;
    for stream in listener.incoming() {
        let _ = process(&m, stream?);
    }
    Ok(())
}
