import 'dart:async';
import 'dart:ffi' as ffi;
import 'package:ffi/ffi.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:connectanum_core/flatbuffers_serializer.dart' as flatbuffers;
import 'package:connectanum_core/connectanum_core.dart';
import 'package:connectanum_core/json_serializer.dart' as serializer_json;
import 'package:connectanum_core/msgpack_serializer.dart' as serializer_msgpack;
import 'package:connectanum_core/cbor_serializer.dart' as serializer_cbor;

import '../../transport/abstract_transport.dart';
import '../../transport/native/canonical_base64_io.dart';
import '../dart_transport_copy_metrics.dart';
import '../direct_read_socket_io.dart';
import 'websocket_transport_serialization.dart';
import 'byte_frame_http_client_io.dart';

/// This transport type is used to connect via web sockets
/// in a dart vm environment. A known issue is that this
/// transport does not support auto reconnnect in the dart vm
/// use [SocketTransport] instead! This may not work if your
/// router does not raw socket transport
class WebSocketTransport extends AbstractTransport {
  final String _url;
  final AbstractSerializer _serializer;
  final String _serializerType;
  final bool _allowInsecureCertificates;
  final Object? _tlsSecurityContext;

  /// The keys of the map are the header
  /// fields and the values are either String or List of String
  final Map<String, dynamic>? _headers;
  bool _goodbyeSent = false;
  bool _goodbyeReceived = false;
  WebSocket? _socket;
  HttpClient? _httpClient;
  CanonicalJsonFrameKinds? _jsonFrameKinds;
  int _openAttempt = 0;
  flatbuffers.FlatBuffersSessionProfile? _flatBuffersProfile;
  Completer? _onConnectionLost;
  Completer? _onDisconnect;
  late Completer _onReady;

  WebSocketTransport(
    this._url,
    this._serializer,
    this._serializerType, [
    this._headers,
    bool allowInsecureCertificates = false,
    Object? tlsSecurityContext,
  ]) : _allowInsecureCertificates = allowInsecureCertificates,
       _tlsSecurityContext = tlsSecurityContext,
       assert(
         _serializerType == WebSocketSerialization.serializationJson ||
             _serializerType == WebSocketSerialization.serializationMsgpack ||
             _serializerType == WebSocketSerialization.serializationCbor ||
             _serializerType == WebSocketSerialization.serializationFlatBuffers,
       ) {
    if ((_serializerType == WebSocketSerialization.serializationFlatBuffers) !=
        (_serializer is flatbuffers.Serializer)) {
      throw ArgumentError('FlatBuffers transport requires its matching codec');
    }
    installNativeCanonicalBase64Codecs(
      _serializer,
      reserveWebSocketEnvelope: true,
    );
  }

  factory WebSocketTransport.withJsonSerializer(
    String url, [
    Map<String, dynamic>? headers,
    bool allowInsecureCertificates = false,
    Object? tlsSecurityContext,
  ]) => WebSocketTransport(
    url,
    serializer_json.Serializer(),
    WebSocketSerialization.serializationJson,
    headers,
    allowInsecureCertificates,
    tlsSecurityContext,
  );

  factory WebSocketTransport.withMsgpackSerializer(
    String url, [
    Map<String, dynamic>? headers,
    bool allowInsecureCertificates = false,
    Object? tlsSecurityContext,
  ]) => WebSocketTransport(
    url,
    serializer_msgpack.Serializer(),
    WebSocketSerialization.serializationMsgpack,
    headers,
    allowInsecureCertificates,
    tlsSecurityContext,
  );

  factory WebSocketTransport.withCborSerializer(
    String url, [
    Map<String, dynamic>? headers,
    bool allowInsecureCertificates = false,
    Object? tlsSecurityContext,
  ]) => WebSocketTransport(
    url,
    serializer_cbor.Serializer(),
    WebSocketSerialization.serializationCbor,
    headers,
    allowInsecureCertificates,
    tlsSecurityContext,
  );

  factory WebSocketTransport.withFlatBuffersSerializer(
    String url, [
    Map<String, dynamic>? headers,
    bool allowInsecureCertificates = false,
    Object? tlsSecurityContext,
  ]) => WebSocketTransport(
    url,
    flatbuffers.Serializer(),
    WebSocketSerialization.serializationFlatBuffers,
    headers,
    allowInsecureCertificates,
    tlsSecurityContext,
  );

  /// Calling close will close the underlying socket connection
  @override
  Future<void> close({error}) {
    _openAttempt += 1;
    final socket = _socket;
    final client = _httpClient;
    _httpClient = null;
    final closeFuture = socket?.close() ?? Future<void>.value();
    client?.close(force: socket == null);
    complete(_onDisconnect, error);
    return closeFuture;
  }

  /// on connection lost will only complete if the other end closes unexpectedly
  @override
  Completer? get onConnectionLost => _onConnectionLost;

  /// on disconnect will complete whenever the socket connection closes down
  @override
  Completer? get onDisconnect => _onDisconnect;

  /// This method will return true if the underlying socket has a ready state of open
  @override
  bool get isOpen {
    return _socket != null && _socket!.readyState == WebSocket.open;
  }

  /// for this transport this is equal to [isOpen]
  @override
  bool get isReady => isOpen;

  /// This future completes as soon as the connection is established and fully initialized
  @override
  Future<void> get onReady => _onReady.future;

  /// This method opens the underlying socket connection and prepares all state completers.
  /// Since dart does not handle states for io WebSockets, this class contains a custom ping pong
  /// mechanism to achieve connection states. The [pingInterval] controls the ping pong mechanism.
  /// As soon as the web socket connection is established, the returning future will complete
  /// or fail respectively
  @override
  Future<void> open({Duration? pingInterval}) async {
    final openAttempt = ++_openAttempt;
    _flatBuffersProfile = _serializer is flatbuffers.Serializer
        ? const flatbuffers.FlatBuffersSessionProfile.client()
        : null;
    _onReady = Completer();
    _onDisconnect = Completer();
    _onConnectionLost = Completer();
    _goodbyeSent = false;
    _goodbyeReceived = false;
    _socket = null;
    _httpClient?.close(force: true);
    final securityContext = _tlsSecurityContext as SecurityContext?;
    final client = HttpClient(context: securityContext);
    _httpClient = client;
    if (Uri.parse(_url).scheme == 'ws' &&
        IOOverrides.current == null &&
        HttpOverrides.current == null &&
        (Platform.isLinux || Platform.isMacOS)) {
      client.connectionFactory = (uri, proxyHost, proxyPort) {
        if (uri.scheme == 'https' && proxyHost == null) {
          return SecureSocket.startConnect(
            uri.host,
            uri.port,
            context: securityContext,
            onBadCertificate: (_) => _allowInsecureCertificates,
          );
        }
        return uri.scheme == 'http'
            ? DirectReadSocket.startConnect(
                proxyHost ?? uri.host,
                proxyPort ?? uri.port,
              )
            : Socket.startConnect(proxyHost ?? uri.host, proxyPort ?? uri.port);
      };
    }
    try {
      if (_allowInsecureCertificates) {
        client.badCertificateCallback =
            (X509Certificate certificate, String host, int port) => true;
      }
      final binaryCoalescing =
          _serializerType == WebSocketSerialization.serializationCbor ||
          _serializerType == WebSocketSerialization.serializationMsgpack;
      final kinds =
          binaryCoalescing || nativeCanonicalByteFramesAvailable(_serializer)
          ? CanonicalJsonFrameKinds(adaptJson: !binaryCoalescing)
          : null;
      _jsonFrameKinds = kinds;
      final socket = await WebSocket.connect(
        _url,
        protocols: [_serializerType],
        headers: _headers,
        customClient: kinds == null
            ? client
            : canonicalJsonByteFrameClient(client, kinds: kinds),
      );
      if (openAttempt != _openAttempt) {
        client.close(force: true);
        await socket.close();
        return;
      }
      if (_serializerType == WebSocketSerialization.serializationFlatBuffers &&
          socket.protocol != _serializerType) {
        final error = UnsupportedError(
          'FlatBuffers WebSocket subprotocol was not negotiated',
        );
        final onConnectionLost = _onConnectionLost!;
        if (!onConnectionLost.isCompleted) onConnectionLost.complete(error);
        if (identical(_httpClient, client)) _httpClient = null;
        client.close(force: true);
        await socket.close(WebSocketStatus.protocolError);
        throw error;
      }
      _socket = socket;
      _onReady.complete();
      if (pingInterval != null) {
        socket.pingInterval = Duration(
          milliseconds: (pingInterval.inMilliseconds * 2 / 3).floor(),
        );
      }
    } on IOException catch (exception) {
      if (identical(_httpClient, client)) {
        _httpClient = null;
      }
      client.close(force: true);
      if (openAttempt == _openAttempt && !_onConnectionLost!.isCompleted) {
        _onConnectionLost!.complete(exception);
      }
    }
  }

  /// This method takes a [message], serializes it to a JSON and passes it to
  /// the underlying socket.
  @override
  void send(AbstractMessage message) {
    if (!isOpen) throw StateError('WebSocket transport is not open.');
    final nextProfile = _flatBuffersProfile?.prepareOutgoing(message);
    _sendMessage(message);
    _flatBuffersProfile = nextProfile;
    if (message is Goodbye) _goodbyeSent = true;
  }

  void _sendMessage(AbstractMessage message) {
    final fragments = _serializer.serializeFragments(message);
    if (fragments != null && fragments.isNotEmpty) {
      // dart:io accepts only complete WebSocket messages, not frame segments.
      final nativeFrame = takeNativeCanonicalBase64Frame(fragments);
      final Uint8List serializedMessage;
      if (nativeFrame != null) {
        serializedMessage = nativeFrame.bytes;
      } else {
        final length = fragments.fold<int>(
          0,
          (length, part) => length + part.length,
        );
        if (fragments.length > 1 && length >= 65536) {
          final bytes = malloc<ffi.Uint8>(
            length,
          ).asTypedList(length, finalizer: malloc.nativeFree);
          var offset = 0;
          for (final part in fragments) {
            bytes.setRange(offset, offset + part.length, part);
            offset += part.length;
          }
          serializedMessage = bytes;
        } else {
          final builder = BytesBuilder(copy: false);
          for (final fragment in fragments) {
            builder.add(fragment);
          }
          serializedMessage = builder.takeBytes();
        }
      }
      if (fragments.length > 1 && serializedMessage.isNotEmpty) {
        DartTransportCopyMetrics.recordWebSocketFragmentCoalesceCopy(
          nativeFrame?.copiedBytes ?? serializedMessage.length,
        );
      }
      if (serializedMessage.isEmpty) {
        _sendSerializedMessage(message);
        return;
      }
      if (_serializerType == WebSocketSerialization.serializationJson) {
        _socket!.addUtf8Text(serializedMessage);
      } else {
        _socket!.add(serializedMessage);
      }
      return;
    }
    _sendSerializedMessage(message);
  }

  void _sendSerializedMessage(AbstractMessage message) {
    if (_serializerType == WebSocketSerialization.serializationJson) {
      _socket!.addUtf8Text(
        utf8.encoder.convert(_serializer.serialize(message)),
      );
    } else {
      _socket!.add(_serializer.serialize(message));
    }
  }

  /// This method return a [Stream] that streams all incoming messages as unserialized
  /// objects.
  @override
  Stream<AbstractMessage?> receive() {
    final socket = _socket;
    if (socket == null) throw StateError('Transport is not open.');
    final openAttempt = _openAttempt;
    final onDisconnect = _onDisconnect!;
    final onConnectionLost = _onConnectionLost!;
    final kinds = _jsonFrameKinds;
    socket.done.then(
      (done) {
        kinds?.clear();
        if ((socket.closeCode == null || socket.closeCode! > 1000) &&
            !_goodbyeSent &&
            !_goodbyeReceived) {
          complete(onConnectionLost, null);
        } else {
          complete(onDisconnect, null);
        }
      },
      onError: (error) {
        if (!onDisconnect.isCompleted) {
          complete(onConnectionLost, error);
        }
      },
    );
    return socket.map((messageEvent) {
      if (openAttempt != _openAttempt || !identical(_socket, socket)) {
        return null;
      }
      try {
        final message = _decodeInboundMessage(messageEvent, kinds);
        if (_flatBuffersProfile case final profile?) {
          _flatBuffersProfile = profile.acceptIncoming(message);
        }
        if (message is Goodbye && identical(_socket, socket)) {
          _goodbyeReceived = true;
        }
        return message;
      } on Object catch (error) {
        if (openAttempt == _openAttempt && identical(_socket, socket)) {
          _handleInboundMessageError(error);
        }
        return null;
      }
    });
  }

  AbstractMessage _decodeInboundMessage(
    Object messageEvent,
    CanonicalJsonFrameKinds? kinds,
  ) {
    if (_serializerType == WebSocketSerialization.serializationJson) {
      final wireText = kinds?.active == true ? kinds!.take() : null;
      final serializer = _serializer as serializer_json.Serializer;
      final adapted = messageEvent is Uint8List && wireText == true;
      final message = adapted
          ? serializer.deserializeFromTextBytes(messageEvent)
          : serializer.deserializeFromString(messageEvent as String);
      final payloadLength = messageEvent is String
          ? messageEvent.length
          : (messageEvent as Uint8List).length;
      if (message == null) {
        throw FormatException(
          'Could not deserialize inbound WebSocket WAMP message '
          '(serializer: $_serializerType, payloadLength: $payloadLength)',
        );
      }
      return message;
    }

    final Uint8List payload;
    if (messageEvent is Uint8List) {
      payload = messageEvent;
    } else {
      payload = Uint8List.fromList(messageEvent as List<int>);
    }

    final message = _serializer.deserialize(payload);
    if (message == null) {
      throw FormatException(
        'Could not deserialize inbound WebSocket WAMP message '
        '(serializer: $_serializerType, payloadLength: ${payload.length})',
      );
    }
    return message;
  }

  void _handleInboundMessageError(Object error) {
    final closeFuture = close(error: error);
    if (!_onConnectionLost!.isCompleted) {
      _onConnectionLost!.complete(error);
    }
    unawaited(closeFuture);
  }
}
