use alloc::vec::Vec;
use core::mem;
use core::ops::Range;
#[cfg(feature = "std")]
use std::io;

#[cfg(feature = "std")]
use crate::msgs::message::MAX_WIRE_SIZE;

/// Conversion from a slice within a larger buffer into
/// a `Range` offset within.
#[derive(Debug)]
pub(crate) struct Locator {
    bounds: Range<*const u8>,
}

impl Locator {
    #[inline]
    pub(crate) fn new(slice: &[u8]) -> Self {
        Self {
            bounds: slice.as_ptr_range(),
        }
    }

    #[inline]
    pub(crate) fn locate(&self, slice: &[u8]) -> Range<usize> {
        let bounds = slice.as_ptr_range();
        debug_assert!(self.fully_contains(slice));
        let start = bounds.start as usize - self.bounds.start as usize;
        let len = bounds.end as usize - bounds.start as usize;
        Range {
            start,
            end: start + len,
        }
    }

    #[inline]
    pub(crate) fn fully_contains(&self, slice: &[u8]) -> bool {
        let bounds = slice.as_ptr_range();
        bounds.start >= self.bounds.start && bounds.end <= self.bounds.end
    }
}

/// Conversion from a `Range` offset to the original slice.
pub(crate) struct Delocator<'b> {
    slice: &'b [u8],
}

impl<'b> Delocator<'b> {
    #[inline]
    pub(crate) fn new(slice: &'b [u8]) -> Self {
        Self { slice }
    }

    #[inline]
    pub(crate) fn slice_from_range(&'_ self, range: &Range<usize>) -> &'b [u8] {
        // safety: this unwrap is safe so long as `range` came from `locate()`
        // for the same buffer
        self.slice.get(range.clone()).unwrap()
    }

    #[inline]
    pub(crate) fn locator(self) -> Locator {
        Locator::new(self.slice)
    }
}

/// Reordering the underlying buffer based on ranges.
pub(crate) struct Coalescer<'b> {
    slice: &'b mut [u8],
}

impl<'b> Coalescer<'b> {
    #[inline]
    pub(crate) fn new(slice: &'b mut [u8]) -> Self {
        Self { slice }
    }

    #[inline]
    pub(crate) fn copy_within(&mut self, from: Range<usize>, to: Range<usize>) {
        debug_assert!(from.len() == to.len());
        debug_assert!(self.slice.get(from.clone()).is_some());
        debug_assert!(self.slice.get(to.clone()).is_some());
        #[cfg(feature = "connectanum-copy-observer")]
        let moved = if from.start == to.start { 0 } else { from.len() };
        self.slice.copy_within(from, to.start);
        #[cfg(feature = "connectanum-copy-observer")]
        crate::copy_observer::deframer_move_copy(moved);
    }

    #[inline]
    pub(crate) fn delocator(self) -> Delocator<'b> {
        Delocator::new(self.slice)
    }
}

/// Accounting structure tracking progress in parsing a single buffer.
#[derive(Clone, Debug)]
pub(crate) struct BufferProgress {
    /// Prefix of the buffer that has been processed so far.
    ///
    /// `processed` may exceed `discard`, that means we have parsed
    /// some buffer, but are still using it.  This happens due to
    /// in-place decryption of incoming records, and in-place
    /// reassembly of handshake messages.
    ///
    /// 0 <= processed <= len
    processed: usize,

    /// Prefix of the buffer that can be removed.
    ///
    /// If `discard` exceeds `processed`, that means we are ignoring
    /// data without processing it.
    ///
    /// 0 <= discard <= len
    discard: usize,
}

impl BufferProgress {
    pub(super) fn new(processed: usize) -> Self {
        Self {
            processed,
            discard: 0,
        }
    }

    #[inline]
    pub(crate) fn add_discard(&mut self, discard: usize) {
        self.discard += discard;
    }

    #[inline]
    pub(crate) fn add_processed(&mut self, processed: usize) {
        self.processed += processed;
    }

    #[inline]
    pub(crate) fn take_discard(&mut self) -> usize {
        // the caller is about to discard `discard` bytes
        // from the front of the buffer.  adjust `processed`
        // down by the same amount.
        self.processed = self
            .processed
            .saturating_sub(self.discard);
        mem::take(&mut self.discard)
    }

    #[inline]
    pub(crate) fn processed(&self) -> usize {
        self.processed
    }
}

#[derive(Default, Debug)]
pub(crate) struct DeframerVecBuffer {
    /// Buffer of data read from the socket, in the process of being parsed into messages.
    ///
    /// For buffer size management, checkout out the [`DeframerVecBuffer::prepare_read()`] method.
    buf: Vec<u8>,

    /// What size prefix of `buf` is used.
    used: usize,
}

impl DeframerVecBuffer {
    /// Discard `taken` bytes from the start of our buffer.
    pub(crate) fn discard(&mut self, taken: usize) {
        #[allow(clippy::comparison_chain)]
        if taken < self.used {
            /* Before:
             * +----------+----------+----------+
             * | taken    | pending  |xxxxxxxxxx|
             * +----------+----------+----------+
             * 0          ^ taken    ^ self.used
             *
             * After:
             * +----------+----------+----------+
             * | pending  |xxxxxxxxxxxxxxxxxxxxx|
             * +----------+----------+----------+
             * 0          ^ self.used
             */

            self.buf
                .copy_within(taken..self.used, 0);
            #[cfg(feature = "connectanum-copy-observer")]
            if taken > 0 {
                crate::copy_observer::deframer_move_copy(self.used - taken);
            }
            self.used -= taken;
        } else if taken >= self.used {
            self.used = 0;
        }
    }

    pub(crate) fn filled_mut(&mut self) -> &mut [u8] {
        &mut self.buf[..self.used]
    }

    pub(crate) fn filled(&self) -> &[u8] {
        &self.buf[..self.used]
    }
}

#[cfg(feature = "std")]
impl DeframerVecBuffer {
    const READ_SIZE: usize = 4096;

    /// Read some bytes from `rd`, and add them to the buffer.
    pub(crate) fn read(&mut self, rd: &mut dyn io::Read, in_handshake: bool) -> io::Result<usize> {
        if let Err(err) = self.prepare_read(in_handshake) {
            return Err(io::Error::new(io::ErrorKind::InvalidData, err));
        }

        // Try to do the largest reads possible. Note that if
        // we get a message with a length field out of range here,
        // we do a zero length read.  That looks like an EOF to
        // the next layer up, which is fine.
        let new_bytes = match rd.read(&mut self.buf[self.used..]) {
            Ok(count) => count,
            Err(error) => {
                self.shrink_idle_buffer();
                return Err(error);
            }
        };
        self.used += new_bytes;
        if new_bytes == 0 {
            self.shrink_idle_buffer();
        }
        Ok(new_bytes)
    }

    // A pending/closed reader marks an idle connection. Retain the same small
    // idle buffer without reallocating between records on an active connection.
    fn shrink_idle_buffer(&mut self) {
        if self.used == 0 && self.buf.len() > Self::READ_SIZE {
            self.buf.resize(Self::READ_SIZE, 0);
            self.buf.shrink_to(Self::READ_SIZE);
        }
    }

    /// Resize the internal `buf` if necessary for reading more bytes.
    fn prepare_read(&mut self, is_joining_hs: bool) -> Result<(), &'static str> {
        /// TLS allows for handshake messages of up to 16MB.  We
        /// restrict that to 64KB to limit potential for denial-of-
        /// service.
        const MAX_HANDSHAKE_SIZE: u32 = 0xffff;

        // We allow a maximum of 64k of buffered data for handshake messages only. Enforce this
        // by varying the maximum allowed buffer size here based on whether a prefix of a
        // handshake payload is currently being buffered. Given that the first read of such a
        // payload will only ever be 4k bytes, the next time we come around here we allow a
        // larger buffer size. Once the large message and any following handshake messages in
        // the same flight have been consumed, `pop()` will call `discard()` to reset `used`.
        // At this point, the buffer resizing logic below should reduce the buffer size.
        let allow_max = match is_joining_hs {
            true => MAX_HANDSHAKE_SIZE as usize,
            false => MAX_WIRE_SIZE,
        };

        if self.used >= allow_max {
            return Err("message buffer full");
        }

        // If we can and need to increase the buffer size to allow a 4k read, do so. After
        // dealing with a large handshake message (exceeding `OutboundOpaqueMessage::MAX_WIRE_SIZE`),
        // make sure to reduce the buffer size again (large messages should be rare).
        // Active application records may reuse this bounded allocation. Idle reads
        // shrink it in `read()` after the underlying reader reports no progress.
        // Once the initial read contains a partial application-data record,
        // reserve its bounded remainder instead of growing in repeated 4k steps.
        // This is only an allocation hint: record validation and both existing
        // buffer limits remain unchanged, including joined handshake messages.
        let record_hint = match self.buf.get(..5) {
            Some([23, 3, 3, high, low]) if !is_joining_hs && self.used >= Self::READ_SIZE => {
                usize::from(u16::from_be_bytes([*high, *low])).saturating_add(5)
            }
            _ => 0,
        };
        let need_capacity = Ord::min(allow_max, Ord::max(self.used + Self::READ_SIZE, record_hint));
        if need_capacity > self.buf.len() {
            self.buf.resize(need_capacity, 0);
        } else if self.buf.len() > allow_max {
            self.buf.resize(need_capacity, 0);
            self.buf.shrink_to(need_capacity);
        }

        Ok(())
    }

    /// Append `bytes` to the end of this buffer.
    ///
    /// Return a `Range` saying where it went.
    pub(crate) fn extend(&mut self, bytes: &[u8]) -> Range<usize> {
        let len = bytes.len();
        let start = self.used;
        let end = start + len;
        if self.buf.len() < end {
            self.buf.resize(end, 0);
        }
        self.buf[start..end].copy_from_slice(bytes);
        #[cfg(feature = "connectanum-copy-observer")]
        crate::copy_observer::deframer_append_copy(len);
        self.used += len;
        Range { start, end }
    }
}

/// A borrowed version of [`DeframerVecBuffer`] that tracks discard operations
#[derive(Debug)]
pub(crate) struct DeframerSliceBuffer<'a> {
    // a fully initialized buffer that will be deframed
    buf: &'a mut [u8],
    // number of bytes to discard from the front of `buf` at a later time
    discard: usize,
}

impl<'a> DeframerSliceBuffer<'a> {
    pub(crate) fn new(buf: &'a mut [u8]) -> Self {
        Self { buf, discard: 0 }
    }

    /// Tracks a pending discard operation of `num_bytes`
    pub(crate) fn queue_discard(&mut self, num_bytes: usize) {
        self.discard += num_bytes;
    }

    pub(crate) fn pending_discard(&self) -> usize {
        self.discard
    }

    pub(crate) fn filled_mut(&mut self) -> &mut [u8] {
        &mut self.buf[self.discard..]
    }
}

#[cfg(all(test, feature = "std"))]
mod active_record_buffer_tests {
    use alloc::{string::ToString, vec};
    use super::*;
    use std::io::{Cursor, ErrorKind, Read};

    fn record() -> Vec<u8> {
        let mut wire = vec![23, 3, 3, 0x40, 0];
        wire.resize(16_384 + 5, 0x61);
        wire
    }

    fn warm() -> DeframerVecBuffer {
        let wire = record();
        let mut source = Cursor::new(&wire);
        let mut buffer = DeframerVecBuffer::default();
        assert_eq!(buffer.read(&mut source, false).unwrap(), 4096);
        assert_eq!(buffer.read(&mut source, false).unwrap(), wire.len() - 4096);
        assert_eq!(buffer.filled(), wire);
        buffer.discard(wire.len());
        buffer
    }

    struct Failure(ErrorKind);
    impl Read for Failure {
        fn read(&mut self, _: &mut [u8]) -> io::Result<usize> {
            Err(self.0.into())
        }
    }

    #[test]
    fn active_large_record_reuses_its_bounded_read_buffer() {
        let mut buffer = warm();
        let wire = record();
        let mut source = Cursor::new(&wire);
        assert_eq!(buffer.read(&mut source, false).unwrap(), wire.len());
        assert_eq!(buffer.filled(), wire);
        assert!(buffer.buf.len() <= MAX_WIRE_SIZE);
    }

    #[test]
    fn idle_errors_and_eof_restore_the_initial_read_size() {
        for kind in [
            ErrorKind::WouldBlock,
            ErrorKind::Interrupted,
            ErrorKind::ConnectionReset,
        ] {
            let mut buffer = warm();
            assert_eq!(
                buffer.read(&mut Failure(kind), false).unwrap_err().kind(),
                kind
            );
            assert_eq!(buffer.buf.len(), 4096);
            assert_eq!(buffer.buf.capacity(), 4096);
            assert!(buffer.filled().is_empty());
            assert_eq!(
                buffer.read(&mut Cursor::new(record()), false).unwrap(),
                4096
            );
        }
        let mut buffer = warm();
        assert_eq!(buffer.read(&mut io::empty(), false).unwrap(), 0);
        assert_eq!(buffer.buf.len(), 4096);
        assert_eq!(buffer.buf.capacity(), 4096);
    }

    #[test]
    fn pending_record_bytes_survive_would_block() {
        let wire = record();
        let mut buffer = DeframerVecBuffer::default();
        assert_eq!(
            buffer.read(&mut Cursor::new(&wire[..4096]), false).unwrap(),
            4096
        );
        assert_eq!(
            buffer
                .read(&mut Failure(ErrorKind::WouldBlock), false)
                .unwrap_err()
                .kind(),
            ErrorKind::WouldBlock
        );
        assert_eq!(buffer.filled(), &wire[..4096]);
        assert_eq!(
            buffer.read(&mut Cursor::new(&wire[4096..]), false).unwrap(),
            wire.len() - 4096
        );
        assert_eq!(buffer.filled(), wire);
        assert!(buffer.buf.len() <= MAX_WIRE_SIZE);
    }

    #[test]
    fn joined_handshake_and_normal_read_limits_stay_unchanged() {
        let mut buffer = DeframerVecBuffer::default();
        buffer.extend(&vec![0; 65_534]);
        assert_eq!(buffer.read(&mut Cursor::new([0]), true).unwrap(), 1);
        assert_eq!(buffer.buf.len(), 65_535);
        assert_eq!(
            buffer
                .read(&mut Cursor::new([0]), true)
                .unwrap_err()
                .to_string(),
            "message buffer full"
        );
        buffer.discard(65_535);
        buffer.prepare_read(false).unwrap();
        assert_eq!(buffer.buf.len(), 4096);
    }
}
