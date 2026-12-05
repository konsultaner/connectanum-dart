use std::io::{self, Read};
use std::sync::Arc;

struct ReadProbe {
    wire: Vec<u8>,
    offset: usize,
    requests: Vec<usize>,
    first_limit: usize,
}

impl Read for ReadProbe {
    fn read(&mut self, output: &mut [u8]) -> io::Result<usize> {
        let limit = if self.requests.is_empty() {
            self.first_limit
        } else {
            usize::MAX
        };
        self.requests.push(output.len());
        let count = output.len().min(limit).min(self.wire.len() - self.offset);
        output[..count].copy_from_slice(&self.wire[self.offset..self.offset + count]);
        self.offset += count;
        Ok(count)
    }
}

fn client() -> rustls::ClientConnection {
    let config = rustls::ClientConfig::builder_with_provider(Arc::new(
        rustls::crypto::ring::default_provider(),
    ))
    .with_protocol_versions(&[&rustls::version::TLS13])
    .unwrap()
    .with_root_certificates(rustls::RootCertStore::empty())
    .with_no_client_auth();
    rustls::ClientConnection::new(Arc::new(config), "localhost".try_into().unwrap()).unwrap()
}

fn probe(kind: u8, declared: u16, supplied: usize, first_limit: usize) -> ReadProbe {
    let mut wire = vec![kind, 3, 3];
    wire.extend_from_slice(&declared.to_be_bytes());
    wire.resize(5 + supplied, 0);
    ReadProbe {
        wire,
        offset: 0,
        requests: vec![],
        first_limit,
    }
}

fn receive(client: &mut rustls::ClientConnection, reader: &mut ReadProbe) -> io::Result<()> {
    while reader.offset < reader.wire.len() {
        let n = client.read_tls(reader)?;
        assert!(n > 0, "stalled TLS input without EOF");
    }
    Ok(())
}

#[test]
fn large_tls_record_avoids_repeated_four_kib_growth_reads() {
    let mut client = client();
    let mut reader = probe(23, 16_384, 16_384, usize::MAX);
    receive(&mut client, &mut reader).unwrap();
    assert_eq!(reader.requests[0], 4096, "initial read limit changed");
    assert!(
        reader.requests.len() <= 2,
        "one full record required {} socket reads: {:?}",
        reader.requests.len(),
        reader.requests
    );
    // Reading a record is not acceptance: these unauthenticated bytes must
    // still fail the unchanged TLS handshake/protocol validation.
    assert!(client.process_new_packets().is_err());
}

#[test]
fn malicious_tls_length_keeps_the_existing_record_buffer_bound() {
    let mut client = client();
    let mut reader = probe(23, u16::MAX, usize::from(u16::MAX), usize::MAX);
    let error = receive(&mut client, &mut reader).unwrap_err();
    assert_eq!(error.kind(), io::ErrorKind::InvalidData);
    assert_eq!(error.to_string(), "message buffer full");
    assert_eq!(reader.offset, 18_437);
    assert_eq!(reader.requests[0], 4096);
}

#[test]
fn handshake_and_short_record_reads_keep_their_existing_growth() {
    let mut client = client();
    let mut handshake = probe(22, 16_384, 16_384, usize::MAX);
    receive(&mut client, &mut handshake).unwrap();
    assert_eq!(handshake.requests.len(), 5);
    let mut client = self::client();
    let mut short = probe(23, 16_384, 16_384, 4095);
    receive(&mut client, &mut short).unwrap();
    assert_eq!(short.requests[0], 4096);
    assert_eq!(
        short.requests[1], 4096,
        "hint activated below the existing initial-read size"
    );
}
