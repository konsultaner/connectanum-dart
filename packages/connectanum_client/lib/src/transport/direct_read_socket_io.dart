import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A dart:io socket that emits each owned read without a second gather copy.
/// Output buffering and backpressure use IOSink; input pause leaves writes live.
/// Internal plain-TCP path for Linux and macOS transports.
class DirectReadSocket extends StreamView<Uint8List> implements Socket {
  static Future<Socket> connect(String host, int port) async =>
      DirectReadSocket.fromRaw(await RawSocket.connect(host, port));

  static Future<ConnectionTask<Socket>> startConnect(
    String host,
    int port,
  ) async {
    final task = await RawSocket.startConnect(host, port);
    return ConnectionTask.fromSocket(
      task.socket.then<Socket>(DirectReadSocket.fromRaw),
      task.cancel,
    );
  }

  factory DirectReadSocket.fromRaw(RawSocket raw) => DirectReadSocket._(
    raw,
    StreamController<Uint8List>(sync: true),
  );

  DirectReadSocket._(this._raw, this._input) : super(_input.stream) {
    _raw.readEventsEnabled = false;
    _raw.writeEventsEnabled = false;
    _consumer = _SocketConsumer(this);
    _output = IOSink(_consumer);
    _done.future.ignore();
    _output.done.then<void>(
      (_) {
        if (!_done.isCompleted) _done.complete(this);
      },
      onError: (Object error, StackTrace stack) => _fail(error, stack),
    );
    _input
      ..onListen = _resumeRead
      ..onPause = () {
        if (!_closed) _raw.readEventsEnabled = false;
      }
      ..onResume = _resumeRead
      ..onCancel = _cancelRead;
    _raw.listen(
      _event,
      onError: _fail,
      onDone: () {
        if (!_closed) _fail(const SocketException('Socket closed'));
      },
    );
  }

  final RawSocket _raw;
  final StreamController<Uint8List> _input;
  final _done = Completer<Socket>();
  late final IOSink _output;
  late final _SocketConsumer _consumer;
  Completer<void>? _writable;
  bool _closed = false;
  bool _readClosed = false;
  bool _writeClosed = false;
  (Object, StackTrace)? _failure;

  void _resumeRead() {
    if (!_closed && !_readClosed) _raw.readEventsEnabled = true;
  }

  void _cancelRead() {
    if (!_readClosed) {
      _readClosed = true;
      if (!_closed) _raw.shutdown(SocketDirection.receive);
    }
    _closeIfFinished();
  }

  void _closeInput() {
    if (!_readClosed) {
      _readClosed = true;
      unawaited(_input.close());
    }
    _closeIfFinished();
  }

  void _closeIfFinished() {
    if (!_closed && _readClosed && _writeClosed) {
      _closed = true;
      unawaited(_raw.close());
    }
  }

  void _event(RawSocketEvent event) {
    if (_closed) return;
    switch (event) {
      case RawSocketEvent.read:
        var read = 0;
        while (!_closed &&
            !_readClosed &&
            !_input.isPaused &&
            read <= 4 * 1024 * 1024) {
          final available = _raw.available();
          if (available == 0) break;
          final data = _raw.read(available);
          if (data == null) break;
          read += data.length;
          _input.add(data);
        }
      case RawSocketEvent.write:
        _raw.writeEventsEnabled = false;
        final pending = _writable;
        _writable = null;
        pending?.complete();
      case RawSocketEvent.readClosed:
        _closeInput();
      case RawSocketEvent.closed:
        if (_writeClosed) {
          _closed = true;
          _closeInput();
        } else {
          _fail(const SocketException('Socket closed'));
        }
    }
  }

  void _fail(Object error, [StackTrace? stack]) {
    if (_failure != null || _closed) return;
    final trace = stack ?? StackTrace.current;
    _failure = (error, trace);
    // Establish the terminal state before notifying reentrant stream listeners.
    _closed = true;
    if (!_done.isCompleted) _done.completeError(error, trace);
    unawaited(_raw.close());
    _consumer.fail(error, trace);
    final pending = _writable;
    _writable = null;
    pending?.completeError(error, trace);
    if (!_readClosed) _input.addError(error, trace);
    _closeInput();
  }

  Future<void> _write(List<int> bytes) async {
    var offset = 0;
    while (offset < bytes.length) {
      final failure = _failure;
      if (failure != null) Error.throwWithStackTrace(failure.$1, failure.$2);
      if (_closed || _writeClosed) throw const SocketException('Socket closed');
      final count = _raw.write(bytes, offset, bytes.length - offset);
      offset += count;
      if (count == 0) {
        final pending = Completer<void>();
        _writable = pending;
        pending.future.ignore();
        _raw.writeEventsEnabled = true;
        await pending.future;
      }
    }
  }

  Future<void> _finishOutput() async {
    final failure = _failure;
    if (failure != null) Error.throwWithStackTrace(failure.$1, failure.$2);
    if (!_writeClosed) {
      _writeClosed = true;
      if (!_closed) _raw.shutdown(SocketDirection.send);
      _closeIfFinished();
    }
  }

  @override
  void destroy() {
    if (_closed) return;
    _closed = true;
    final error = const SocketException('Socket destroyed');
    _consumer.fail(error, StackTrace.current);
    final pending = _writable;
    _writable = null;
    pending?.completeError(error);
    unawaited(_raw.close());
    _closeInput();
    if (!_done.isCompleted) _done.complete(this);
  }

  @override
  InternetAddress get address => _raw.address;
  @override
  InternetAddress get remoteAddress => _raw.remoteAddress;
  @override
  int get port => _raw.port;
  @override
  int get remotePort => _raw.remotePort;
  @override
  bool setOption(SocketOption option, bool enabled) =>
      _raw.setOption(option, enabled);
  @override
  Uint8List getRawOption(RawSocketOption option) => _raw.getRawOption(option);
  @override
  void setRawOption(RawSocketOption option) => _raw.setRawOption(option);
  @override
  Encoding get encoding => _output.encoding;
  @override
  set encoding(Encoding value) {
    _output.encoding = value;
  }

  @override
  void add(List<int> bytes) => _output.add(bytes);
  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      throw UnsupportedError('Socket.addError');
  @override
  Future<void> addStream(Stream<List<int>> stream) => _output.addStream(stream);
  @override
  void write(Object? object) => _output.write(object);
  @override
  void writeAll(Iterable objects, [String separator = '']) =>
      _output.writeAll(objects, separator);
  @override
  void writeln([Object? object = '']) => _output.writeln(object);
  @override
  void writeCharCode(int charCode) => _output.writeCharCode(charCode);
  @override
  Future<void> flush() => _output.flush();
  @override
  Future<Socket> close() {
    _output.close();
    return _done.future;
  }

  @override
  Future<Socket> get done => _done.future;
}

class _SocketConsumer implements StreamConsumer<List<int>> {
  _SocketConsumer(this.socket);
  final DirectReadSocket socket;
  StreamSubscription<List<int>>? _subscription;
  Completer<void>? _completion;

  void fail(Object error, StackTrace stack) {
    final completion = _completion;
    if (completion == null || completion.isCompleted) return;
    completion.completeError(error, stack);
    unawaited(_subscription?.cancel());
  }

  @override
  Future<void> addStream(Stream<List<int>> stream) {
    final completion = Completer<void>();
    _completion = completion;
    _subscription = stream.listen(
      (bytes) {
        _subscription!.pause();
        socket
            ._write(bytes)
            .then<void>(
              (_) {
                if (!completion.isCompleted) _subscription!.resume();
              },
              onError: (Object error, StackTrace stack) {
                fail(error, stack);
                socket._fail(error, stack);
              },
            );
      },
      onError: (Object error, StackTrace stack) {
        fail(error, stack);
        // A failed outgoing source is not an incoming network error. Match
        // Socket.addStream: reject that write and close the input with EOF.
        socket.destroy();
      },
      onDone: () {
        if (!completion.isCompleted) completion.complete();
      },
    );
    return completion.future;
  }

  @override
  Future<void> close() => socket._finishOutput();
}
