import 'owned_file_chunks.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:connectanum_core/connectanum_core.dart';

import '../protocol/session.dart';
import 'file_transfer_digest.dart';
import 'file_transfer_digest_stub.dart'
    if (dart.library.io) 'file_transfer_digest_io.dart'
    as digest_factory;

/// Metadata key used by the Connectanum progressive file-transfer contract.
const String wampFileMetadataKey = 'x_connectanum_file';

/// Default chunk size for production file transfers.
const int defaultWampFileChunkSize = 4 * 1024 * 1024;

/// Versioned metadata for a progressive WAMP file transfer.
class WampFileMetadata {
  WampFileMetadata({
    required this.name,
    required this.size,
    required this.chunkSize,
    this.contentType,
    this.sha256Digest,
    Map<String, dynamic>? custom,
  }) : custom = Map<String, dynamic>.unmodifiable(
         custom ?? const <String, dynamic>{},
       ) {
    _validate();
  }

  factory WampFileMetadata.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Unsupported file metadata version');
    }
    final custom = json['custom'];
    if (custom != null && custom is! Map) {
      throw const FormatException('File metadata custom must be an object');
    }
    return WampFileMetadata(
      name: json['name'] as String? ?? '',
      size: json['size'] as int? ?? -1,
      chunkSize: json['chunk_size'] as int? ?? -1,
      contentType: json['content_type'] as String?,
      sha256Digest: json['sha256'] as String?,
      custom: custom == null ? null : Map<String, dynamic>.from(custom as Map),
    );
  }

  final String name;
  final int size;
  final int chunkSize;
  final String? contentType;
  final String? sha256Digest;
  final Map<String, dynamic> custom;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'version': 1,
      'name': name,
      'size': size,
      'chunk_size': chunkSize,
      if (contentType != null) 'content_type': contentType,
      if (sha256Digest != null) 'sha256': sha256Digest!.toLowerCase(),
      if (custom.isNotEmpty) 'custom': custom,
    };
  }

  void _validate() {
    if (name.isEmpty || name.length > 1024 || name.contains('\u0000')) {
      throw ArgumentError.value(name, 'name', 'must be 1-1024 safe chars');
    }
    if (size < 0) {
      throw RangeError.value(size, 'size', 'must be >= 0');
    }
    if (chunkSize <= 0) {
      throw RangeError.value(chunkSize, 'chunkSize', 'must be > 0');
    }
    final type = contentType;
    if (type != null && (type.isEmpty || type.length > 255)) {
      throw ArgumentError.value(
        type,
        'contentType',
        'must be 1-255 chars when set',
      );
    }
    final digest = sha256Digest;
    if (digest != null && !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(digest)) {
      throw ArgumentError.value(
        digest,
        'sha256Digest',
        'must be a 64-character hexadecimal SHA-256 digest',
      );
    }
  }
}

/// Re-openable byte source used by [WampFileSession.setFile].
class WampFileSource {
  WampFileSource({
    required this.name,
    required this.length,
    required this.openRead,
    this.openReadChunks,
    this.contentType,
    this.sha256Digest,
    this.nativePath,
    Map<String, dynamic>? custom,
  }) : custom = Map<String, dynamic>.unmodifiable(
         custom ?? const <String, dynamic>{},
       );

  factory WampFileSource.bytes(
    Uint8List bytes, {
    required String name,
    String? contentType,
    String? sha256Digest,
    Map<String, dynamic>? custom,
  }) {
    return WampFileSource(
      name: name,
      length: bytes.length,
      openRead: () => Stream<Uint8List>.value(bytes),
      contentType: contentType,
      sha256Digest: sha256Digest,
      custom: custom,
    );
  }

  final String name;
  final int length;
  final Stream<Uint8List> Function() openRead;
  final Stream<Uint8List> Function(int chunkSize)? openReadChunks;
  final String? contentType;
  final String? sha256Digest;
  final String? nativePath;
  final Map<String, dynamic> custom;
}

/// Immutable completion information supplied to [WampFileSink.close].
class WampFileReceipt {
  const WampFileReceipt({
    required this.metadata,
    required this.receivedBytes,
    required this.sha256Digest,
  });

  final WampFileMetadata metadata;
  final int receivedBytes;
  final String sha256Digest;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': metadata.name,
      'size': receivedBytes,
      'sha256': sha256Digest,
    };
  }
}

/// Backpressure-aware destination for incoming file chunks.
abstract class WampFileSink {
  FutureOr<void> add(Uint8List chunk);

  FutureOr<Map<String, dynamic>?> close(WampFileReceipt receipt);

  /// May run concurrently with an in-flight [add] to unblock failed transfers.
  FutureOr<void> abort(Object error) {}
}

/// Opt-in for sinks that stop accessing each chunk when [WampFileSink.add]
/// completes.
///
/// Implementations must not retain, read, or mutate a chunk after the returned
/// future completes. This permits its native allocation to be released or
/// transferred directly to a background checksum worker.
abstract interface class WampFileSinkConsumesChunks {}

typedef WampFileSinkFactory =
    FutureOr<WampFileSink> Function(WampFileMetadata metadata);

/// Local validation or source-stream failure while sending a file.
class WampFileTransferException implements Exception {
  const WampFileTransferException(this.message);

  final String message;

  @override
  String toString() => 'WampFileTransferException: $message';
}

/// High-level progressive file delivery for an established WAMP session.
extension WampFileSession on Session {
  Future<Result> setFile(
    String procedure,
    WampFileSource source, {
    int chunkSize = defaultWampFileChunkSize,
    Duration timeout = const Duration(minutes: 5),
    CallOptions? options,
  }) async {
    if (timeout.isNegative) {
      throw ArgumentError.value(timeout, 'timeout', 'must not be negative');
    }
    final metadata = WampFileMetadata(
      name: source.name,
      size: source.length,
      chunkSize: chunkSize,
      contentType: source.contentType,
      sha256Digest: source.sha256Digest,
      custom: source.custom,
    );
    final cancel = Completer<String>();
    final call = startProgressiveCall(
      procedure,
      argumentsKeywords: <String, dynamic>{
        wampFileMetadataKey: metadata.toJson(),
      },
      options: _fileCallOptions(options, timeout),
      cancelCompleter: cancel,
      enableFileSegments: source.nativePath != null,
    );
    Result? completedFinalResult;
    Object? finalError;
    StackTrace? finalStackTrace;
    final finalResultCompletion = call.results
        .firstWhere((result) => !result.isProgressive())
        .then<void>(
          (result) {
            completedFinalResult = result;
          },
          onError: (Object error, StackTrace stackTrace) {
            finalError = error;
            finalStackTrace = stackTrace;
          },
        );

    Future<Result> awaitFinalResult() async {
      await finalResultCompletion;
      final error = finalError;
      if (error != null) {
        return Future<Result>.error(error, finalStackTrace);
      }
      final result = completedFinalResult;
      if (result == null) {
        throw WampFileTransferException(
          'Remote procedure closed without a final result',
        );
      }
      return result;
    }

    Future<void> rejectEarlyFinalResult() async {
      final error = finalError;
      if (error != null) {
        await Future<void>.error(error, finalStackTrace);
      }
      if (completedFinalResult != null) {
        throw WampFileTransferException(
          'Remote procedure completed before the file source was exhausted',
        );
      }
    }

    var sentBytes = 0;
    Uint8List? pending;
    try {
      final nativePath = source.nativePath;
      if (nativePath != null &&
          source.length > 0 &&
          call.supportsFileSegments) {
        final nativeSource = call.openFileSource(nativePath, source.length);
        try {
          var offset = 0;
          while (offset < source.length) {
            final remaining = source.length - offset;
            final length = remaining < chunkSize ? remaining : chunkSize;
            if (offset + length == source.length) {
              call.finishFileSegment(
                nativeSource,
                offset: offset,
                length: length,
              );
            } else {
              call.sendFileSegment(
                nativeSource,
                offset: offset,
                length: length,
              );
              await call.drain();
              await rejectEarlyFinalResult();
            }
            offset += length;
          }
        } finally {
          nativeSource.close();
        }
        return await awaitFinalResult();
      }
      final chunks =
          source.openReadChunks?.call(chunkSize) ??
          _rechunkBytes(source.openRead(), chunkSize);
      // Filesystem chunks own their buffers. Read one next chunk while the
      // previous write drains, retaining the original transport backpressure.
      final transferChunks =
          hasOwnedFileChunks(source) && source.openReadChunks != null
          ? _prefetchOwnedFileChunks(chunks)
          : chunks;
      await for (final chunk in transferChunks) {
        if (chunk.length > chunkSize) {
          throw WampFileTransferException(
            'Source emitted a ${chunk.length}-byte chunk above the '
            '$chunkSize-byte limit',
          );
        }
        sentBytes += chunk.length;
        if (sentBytes > source.length) {
          throw WampFileTransferException(
            'Source emitted more than its declared ${source.length} bytes',
          );
        }
        final previous = pending;
        if (previous != null) {
          call.sendLazyChunk(_fileChunkPayload(previous));
          await call.drain();
          await rejectEarlyFinalResult();
        }
        pending = chunk;
      }
      if (sentBytes != source.length) {
        throw WampFileTransferException(
          'Source emitted $sentBytes of its declared ${source.length} bytes',
        );
      }
      call.finishLazy(_fileChunkPayload(pending ?? Uint8List(0)));
      return await awaitFinalResult();
    } catch (error) {
      if (!cancel.isCompleted) {
        cancel.complete(CancelOptions.modeKillNoWait);
      }
      unawaited(finalResultCompletion);
      rethrow;
    }
  }
}

Stream<Uint8List> _prefetchOwnedFileChunks(Stream<Uint8List> source) async* {
  final iterator = StreamIterator<Uint8List>(source);
  Future<bool>? next;
  try {
    next = iterator.moveNext();
    next.ignore();
    while (await next!) {
      final chunk = iterator.current;
      next = iterator.moveNext();
      // A paused consumer still owns this future; awaiting it below preserves
      // its original error while an unconsumed error stays handled on cancel.
      next.ignore();
      yield chunk;
    }
  } finally {
    // Finish the bounded read before cancelling its source. Its unconsumed
    // error must not replace an earlier transport failure during cleanup.
    try {
      await next;
    } catch (_) {
      // A requested error already propagates from the loop above.
    }
    await iterator.cancel();
  }
}

Stream<Uint8List> _rechunkBytes(
  Stream<Uint8List> source,
  int chunkSize,
) async* {
  var buffered = BytesBuilder(copy: false);
  var bufferedBytes = 0;
  await for (final sourceChunk in source) {
    var offset = 0;
    while (offset < sourceChunk.length) {
      final remaining = sourceChunk.length - offset;
      if (bufferedBytes == 0 && remaining >= chunkSize) {
        final end = offset + chunkSize;
        yield offset == 0 && end == sourceChunk.length
            ? sourceChunk
            : Uint8List.sublistView(sourceChunk, offset, end);
        offset = end;
        continue;
      }

      final missing = chunkSize - bufferedBytes;
      final take = remaining < missing ? remaining : missing;
      final end = offset + take;
      buffered.add(
        offset == 0 && end == sourceChunk.length
            ? sourceChunk
            : Uint8List.sublistView(sourceChunk, offset, end),
      );
      bufferedBytes += take;
      offset = end;
      if (bufferedBytes == chunkSize) {
        yield buffered.takeBytes();
        buffered = BytesBuilder(copy: false);
        bufferedBytes = 0;
      }
    }
  }
  if (bufferedBytes > 0) {
    yield buffered.takeBytes();
  }
}

LazyMessagePayload _fileChunkPayload(Uint8List bytes) {
  return LazyMessagePayload.materialized(arguments: <dynamic>[bytes]);
}

CallOptions _fileCallOptions(CallOptions? options, Duration timeout) {
  return CallOptions(
    receiveProgress: options?.receiveProgress,
    timeout: options?.timeout ?? timeout.inMilliseconds,
    discloseMe: options?.discloseMe,
    pptScheme: options?.pptScheme,
    pptSerializer: options?.pptSerializer,
    pptCipher: options?.pptCipher,
    pptKeyId: options?.pptKeyId,
    custom: options?.custom,
  );
}

/// Bounded receiver for the [WampFileSession.setFile] wire contract.
class WampFileReceiver {
  WampFileReceiver._({
    required Session session,
    required WampFileSinkFactory sinkFactory,
    required this.maxConcurrentTransfers,
    required this.maxFileSize,
    required this.maxChunkSize,
    required this.maxBufferedBytes,
    required this.idleTimeout,
  }) : _session = session,
       _sinkFactory = sinkFactory;

  static Future<WampFileReceiver> register(
    Session session,
    String procedure,
    WampFileSinkFactory sinkFactory, {
    RegisterOptions? options,
    int maxConcurrentTransfers = 8,
    int maxFileSize = 16 * 1024 * 1024 * 1024,
    int maxChunkSize = defaultWampFileChunkSize,
    int maxBufferedBytes = 8 * 1024 * 1024,
    Duration idleTimeout = const Duration(seconds: 30),
  }) async {
    if (maxConcurrentTransfers <= 0 ||
        maxFileSize < 0 ||
        maxChunkSize <= 0 ||
        maxBufferedBytes <= 0 ||
        idleTimeout <= Duration.zero) {
      throw ArgumentError('File receiver limits must be positive');
    }
    final receiver = WampFileReceiver._(
      session: session,
      sinkFactory: sinkFactory,
      maxConcurrentTransfers: maxConcurrentTransfers,
      maxFileSize: maxFileSize,
      maxChunkSize: maxChunkSize,
      maxBufferedBytes: maxBufferedBytes,
      idleTimeout: idleTimeout,
    );
    receiver.registration = await session.registerLazyPayloadHandler(
      procedure,
      receiver._onInvocation,
      options: options,
    );
    return receiver;
  }

  static const String invalidMetadataError =
      'connectanum.error.file.invalid_metadata';
  static const String invalidChunkError =
      'connectanum.error.file.invalid_chunk';
  static const String capacityExceededError =
      'connectanum.error.file.capacity_exceeded';
  static const String checksumMismatchError =
      'connectanum.error.file.checksum_mismatch';
  static const String sinkFailedError = 'connectanum.error.file.sink_failed';
  static const String timeoutError = 'connectanum.error.file.timeout';

  final Session _session;
  final WampFileSinkFactory _sinkFactory;
  final int maxConcurrentTransfers;
  final int maxFileSize;
  final int maxChunkSize;
  final int maxBufferedBytes;
  final Duration idleTimeout;
  final Map<int, _WampFileTransferState> _transfers =
      <int, _WampFileTransferState>{};

  late final Registered registration;
  int _bufferedBytes = 0;
  bool _closed = false;

  int get activeTransfers => _transfers.length;
  int get bufferedBytes => _bufferedBytes;

  Future<void> close() async {
    if (_closed) {
      return;
    }
    _closed = true;
    for (final state in _transfers.values.toList(growable: false)) {
      _failState(
        state,
        state.lastInvocation,
        sinkFailedError,
        'File receiver closed',
        respond: false,
      );
    }
    await _session.unregister(registration.registrationId);
  }

  Future<void> _onInvocation(LazyInvocationPayload invocation) async {
    if (_closed) {
      _respondError(
        invocation,
        sinkFailedError,
        'File receiver is closed',
      );
      return;
    }
    final state = _transfers[invocation.requestId];
    if (state == null) {
      _acceptHeader(invocation);
      return;
    }
    _acceptChunk(state, invocation);
  }

  void _acceptHeader(LazyInvocationPayload invocation) {
    final decoded = invocation.toPayload();
    final arguments = decoded.arguments;
    final keywords = decoded.argumentsKeywords;
    if (!invocation.progress ||
        invocation.payload.transparentBinaryPayload != null ||
        arguments?.isNotEmpty == true) {
      _respondError(
        invocation,
        invalidMetadataError,
        'The first invocation must contain progressive metadata only',
      );
      return;
    }
    final rawMetadata = keywords?[wampFileMetadataKey];
    if (keywords == null || keywords.length != 1 || rawMetadata is! Map) {
      _respondError(
        invocation,
        invalidMetadataError,
        'Missing file metadata',
      );
      return;
    }

    late final WampFileMetadata metadata;
    try {
      metadata = WampFileMetadata.fromJson(
        Map<String, dynamic>.from(rawMetadata),
      );
    } catch (_) {
      _respondError(
        invocation,
        invalidMetadataError,
        'Malformed file metadata',
      );
      return;
    }
    if (metadata.size > maxFileSize || metadata.chunkSize > maxChunkSize) {
      _respondError(
        invocation,
        capacityExceededError,
        'Declared file or chunk size exceeds receiver limits',
      );
      return;
    }
    if (_transfers.length >= maxConcurrentTransfers) {
      _respondError(
        invocation,
        capacityExceededError,
        'Concurrent file-transfer limit reached',
      );
      return;
    }

    final state = _WampFileTransferState(metadata, invocation);
    _transfers[invocation.requestId] = state;
    _touch(state);
    state.tail =
        Future<WampFileSink>.sync(
              () => _sinkFactory(metadata),
            )
            .then<void>((sink) async {
              if (state.failed) {
                await sink.abort(
                  state.failure ?? StateError('Transfer failed'),
                );
                return;
              }
              state.sink = sink;
            })
            .catchError((Object error, StackTrace stackTrace) {
              _failState(
                state,
                invocation,
                sinkFailedError,
                'File sink initialization failed',
                cause: error,
              );
            });
  }

  void _acceptChunk(
    _WampFileTransferState state,
    LazyInvocationPayload invocation,
  ) {
    if (state.finalizing || state.failed) {
      _failState(
        state,
        invocation,
        invalidChunkError,
        'File transfer already reached a terminal chunk',
      );
      return;
    }
    final directBytes = invocation.pptScheme == null
        ? digest_factory.nativeFileChunkBytes(invocation.payload.anchor)
        : null;
    Uint8List? bytes = directBytes;
    Map<String, dynamic>? decodedKeywords;
    if (bytes == null) {
      final decoded = invocation.toPayload();
      bytes = _singleBinaryArgument(decoded.arguments);
      decodedKeywords = decoded.argumentsKeywords;
    }
    final chunk = bytes;
    // FlatBuffers keeps the authenticated wire ciphertext alongside the
    // decoded CBOR E2EE arguments. The decoded chunk is the file payload.
    final hasDecodedE2eeChunk =
        invocation.pptScheme == ConnectanumE2eeProfile.scheme &&
        invocation.pptSerializer == ConnectanumE2eeProfile.serializer &&
        invocation.pptCipher != null &&
        bytes != null;

    void releaseChunkStorage() {
      if (chunk != null) {
        digest_factory.releaseNativeFileChunkBytes(chunk);
      }
      digest_factory.releaseNativeFileChunkMessage(invocation.payload.anchor);
    }

    if (chunk == null ||
        (invocation.payload.transparentBinaryPayload != null &&
            !hasDecodedE2eeChunk) ||
        decodedKeywords?.isNotEmpty == true ||
        (invocation.progress && chunk.isEmpty)) {
      releaseChunkStorage();
      _failState(
        state,
        invocation,
        invalidChunkError,
        'Data invocations must contain binary payload only',
      );
      return;
    }
    final chunkLength = chunk.length;
    if (chunkLength > state.metadata.chunkSize ||
        chunkLength > maxChunkSize ||
        state.acceptedBytes + chunkLength > state.metadata.size) {
      releaseChunkStorage();
      _failState(
        state,
        invocation,
        invalidChunkError,
        'File chunk exceeds declared transfer bounds',
      );
      return;
    }
    if (_bufferedBytes + chunkLength > maxBufferedBytes) {
      releaseChunkStorage();
      _failState(
        state,
        invocation,
        capacityExceededError,
        'Buffered file data exceeds receiver limit',
      );
      return;
    }

    final processImmediately = state.sink != null && state.queuedBytes == 0;
    state.lastInvocation = invocation;
    state.acceptedBytes += chunkLength;
    state.queuedBytes += chunkLength;
    _bufferedBytes += chunkLength;
    if (!invocation.progress) {
      state.finalizing = true;
    }
    _touch(state);

    Future<void>? commitChunk() {
      if (state.failed) {
        return null;
      }
      state.digest.add(
        chunk,
        anchor: invocation.payload.anchor,
        consumeNativeOwnership: state.sink is WampFileSinkConsumesChunks,
      );
      state.receivedBytes += chunkLength;
      if (!invocation.progress) {
        return _finishState(state, invocation);
      }
      return null;
    }

    Future<void>? processChunk() {
      if (state.failed) {
        return null;
      }
      final sink = state.sink;
      if (sink == null) {
        throw StateError('File sink was not initialized');
      }
      final addResult = sink.add(chunk);
      if (addResult is Future<void>) {
        return addResult.then<void>((_) async {
          await commitChunk();
        });
      }
      return commitChunk();
    }

    void releaseBufferedBytes() {
      state.queuedBytes -= chunkLength;
      _bufferedBytes -= chunkLength;
      if (state.sink is WampFileSinkConsumesChunks) {
        releaseChunkStorage();
      }
    }

    void failChunk(Object error, StackTrace stackTrace) {
      _failState(
        state,
        invocation,
        sinkFailedError,
        'File sink operation failed',
        cause: error,
      );
    }

    if (processImmediately) {
      try {
        final operation = processChunk();
        if (operation != null) {
          state.tail = operation
              .catchError(failChunk)
              .whenComplete(releaseBufferedBytes);
        } else {
          releaseBufferedBytes();
        }
      } catch (error, stackTrace) {
        failChunk(error, stackTrace);
        releaseBufferedBytes();
      }
      return;
    }

    state.tail = state.tail
        .then<void>((_) async {
          await processChunk();
        })
        .catchError(failChunk)
        .whenComplete(releaseBufferedBytes);
  }

  Future<void> _finishState(
    _WampFileTransferState state,
    LazyInvocationPayload invocation,
  ) async {
    if (state.receivedBytes != state.metadata.size) {
      _failState(
        state,
        invocation,
        invalidChunkError,
        'Received byte count does not match declared file size',
      );
      return;
    }
    final actualDigest = state.finishDigest();
    final expectedDigest = state.metadata.sha256Digest?.toLowerCase();
    if (expectedDigest != null && expectedDigest != actualDigest) {
      _failState(
        state,
        invocation,
        checksumMismatchError,
        'Received file checksum does not match metadata',
      );
      return;
    }
    final receipt = WampFileReceipt(
      metadata: state.metadata,
      receivedBytes: state.receivedBytes,
      sha256Digest: actualDigest,
    );
    final result = await state.sink!.close(receipt);
    if (state.failed) {
      return;
    }
    state.completed = true;
    state.timer?.cancel();
    if (identical(_transfers[invocation.requestId], state)) {
      _transfers.remove(invocation.requestId);
    }
    if (!invocation.isResponseClosed()) {
      invocation.respondWith(
        argumentsKeywords: <String, dynamic>{
          'file': receipt.toJson(),
          'result': ?result,
        },
        options: _fileYieldOptions(invocation),
      );
    }
  }

  void _touch(_WampFileTransferState state) {
    state.timer?.cancel();
    state.timer = Timer(idleTimeout, () {
      _failState(
        state,
        state.lastInvocation,
        timeoutError,
        'File transfer exceeded its idle timeout',
      );
    });
  }

  void _failState(
    _WampFileTransferState state,
    LazyInvocationPayload? invocation,
    String errorUri,
    String message, {
    Object? cause,
    bool respond = true,
  }) {
    if (state.failed || state.completed) {
      return;
    }
    state.failed = true;
    state.failure = cause ?? WampFileTransferException(message);
    state.abortDigest();
    state.timer?.cancel();
    final requestId = state.lastInvocation.requestId;
    if (identical(_transfers[requestId], state)) {
      _transfers.remove(requestId);
    }
    final sink = state.sink;
    if (sink != null && !state.abortStarted) {
      state.abortStarted = true;
      unawaited(
        Future<void>.sync(() => sink.abort(state.failure!)).catchError((_) {}),
      );
    }
    final responder = invocation ?? state.lastInvocation;
    if (respond && !responder.isResponseClosed()) {
      _respondError(responder, errorUri, message);
    }
  }

  void _respondError(
    LazyInvocationPayload invocation,
    String errorUri,
    String message,
  ) {
    if (invocation.isResponseClosed()) {
      return;
    }
    invocation.respondWith(
      isError: true,
      errorUri: errorUri,
      arguments: <dynamic>[message],
    );
  }
}

YieldOptions? _fileYieldOptions(LazyInvocationPayload invocation) {
  if (invocation.pptScheme == null) {
    return null;
  }
  return YieldOptions(
    pptScheme: invocation.pptScheme,
    pptSerializer: invocation.pptSerializer,
    pptCipher: invocation.pptCipher,
    pptKeyId: invocation.pptKeyId,
  );
}

Uint8List? _singleBinaryArgument(List<dynamic>? arguments) {
  if (arguments == null || arguments.length != 1) {
    return null;
  }
  final value = arguments.single;
  if (value is Uint8List) {
    return value;
  }
  if (value is List<int>) {
    return Uint8List.fromList(value);
  }
  return null;
}

class _WampFileTransferState {
  _WampFileTransferState(this.metadata, this.lastInvocation)
    : digest = digest_factory.createFileTransferDigest(
        anchor: lastInvocation.payload.anchor,
        allowNative: lastInvocation.pptScheme == null,
      );

  final WampFileMetadata metadata;
  final FileTransferDigest digest;
  Future<void> tail = Future<void>.value();
  WampFileSink? sink;
  LazyInvocationPayload lastInvocation;
  Timer? timer;
  Object? failure;
  int acceptedBytes = 0;
  int receivedBytes = 0;
  int queuedBytes = 0;
  bool digestClosed = false;
  bool finalizing = false;
  bool failed = false;
  bool completed = false;
  bool abortStarted = false;

  String finishDigest() {
    if (digestClosed) {
      throw StateError('File transfer digest is already finalized');
    }
    try {
      final result = digest.finish();
      digestClosed = true;
      return result;
    } catch (_) {
      digest.abort();
      digestClosed = true;
      rethrow;
    }
  }

  void abortDigest() {
    if (digestClosed) {
      return;
    }
    digestClosed = true;
    digest.abort();
  }
}
