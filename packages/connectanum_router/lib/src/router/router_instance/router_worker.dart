part of '../router_instance.dart';

/// Entry point signature for worker isolates. Custom entry points can be injected
/// in tests to observe scheduling behaviour.
typedef RouterWorkerEntryPoint = void Function(Map<String, Object?> init);

const int _workerCmdProcess = 1;
const int _workerCmdShutdown = 2;
const int _workerCmdAddConnection = 3;
const int _workerCmdRemoveConnection = 4;
const int _workerCmdSendMessage = 5;
const int _workerCmdDrainConnections = 6;
const int _workerCmdSendMessages = 7;

const int _workerEventRegister = 1;
const int _workerEventReady = 2;
const int _workerEventError = 3;
const int _workerEventShutdown = 4;
const int _workerEventConnectionAdded = 5;
const int _workerEventConnectionRemoved = 6;
const int _workerEventDrained = 7;
const int _workerEventCallReceived = 8;
const int _workerEventCallDispatched = 9;
const int _workerEventCallDispatchComplete = 10;
const int _workerEventCallDispatchError = 11;
const int _workerEventPublishRouted = 12;
const int _workerEventWorkerShutdown = 13;
const int _workerEventSessionOpened = 14;

final json_serializer.Serializer _jsonSerializer = json_serializer.Serializer();
final flatbuffers.Serializer _flatBuffersSerializer = flatbuffers.Serializer();
final cbor_serializer.Serializer _cborSerializer = cbor_serializer.Serializer();
final msgpack_serializer.Serializer _msgpackSerializer =
    msgpack_serializer.Serializer();
RealmAuthorizationProviderCache? _workerAuthorizationProviderCache;

RouterListener decodeListener(Map<String, Object?> data) {
  final endpointMap = data['endpoint'] as Map<String, Object?>;
  final sni =
      (endpointMap['sni_certificates'] as List<dynamic>?)
          ?.map((entry) {
            final cert = entry as Map<String, Object?>;
            return SniCertificate(
              hostname: cert['hostname'] as String,
              certificateChainPem: cert['certificate_chain_pem'] as String,
              privateKeyPem: cert['private_key_pem'] as String,
            );
          })
          .toList(growable: false) ??
      const <SniCertificate>[];
  final endpoint = Endpoint(
    host: endpointMap['host'] as String,
    port: endpointMap['port'] as int,
    tlsMode: TlsModeWireFormat.parse(endpointMap['tls_mode'] as String),
    idleTimeout: endpointMap['idle_timeout_ms'] != null
        ? Duration(milliseconds: endpointMap['idle_timeout_ms'] as int)
        : null,
    heartbeatInterval: endpointMap['heartbeat_interval_ms'] != null
        ? Duration(milliseconds: endpointMap['heartbeat_interval_ms'] as int)
        : null,
    heartbeatTimeout: endpointMap['heartbeat_timeout_ms'] != null
        ? Duration(milliseconds: endpointMap['heartbeat_timeout_ms'] as int)
        : null,
    handshakeTimeout: endpointMap['handshake_timeout_ms'] != null
        ? Duration(milliseconds: endpointMap['handshake_timeout_ms'] as int)
        : null,
    maxHttpContentLength: endpointMap['max_http_content_length'] as int?,
    maxRawSocketSizeExponent: endpointMap['max_rawsocket_size_exponent'] as int,
    webSocketPath: endpointMap['websocket_path'] as String?,
    sniCertificates: sni,
  );
  return RouterListener(
    listenerId: data['listenerId'] as int,
    endpoint: endpoint,
    port: data['port'] as int,
    http3Port: (data['http3Port'] as int?) ?? 0,
  );
}

ListenerSettings lookupListenerSettings(
  RouterSettings settings,
  RouterListener listener,
) {
  final target = '${listener.endpoint.host}:${listener.endpoint.port}';
  return settings.listeners.firstWhere(
    (entry) => entry.endpoint == target,
    orElse: () => settings.listeners.isNotEmpty
        ? settings.listeners.first
        : ListenerSettings(type: 'rawsocket', endpoint: target),
  );
}

RouterListener resolveListener(
  Map<int, RouterListener> registry,
  RouterSettings settings,
  int listenerId,
) {
  final existing = registry[listenerId];
  if (existing != null) {
    return existing;
  }
  RouterListener? template;
  if (registry.isNotEmpty) {
    template = registry.values.first;
  }

  String host = template?.endpoint.host ?? '0.0.0.0';
  int port = template?.endpoint.port ?? 0;
  final tlsMode = template?.endpoint.tlsMode ?? TlsMode.disabled;
  final idleTimeout = template?.endpoint.idleTimeout;
  final handshakeTimeout = template?.endpoint.handshakeTimeout;
  final maxHttp = template?.endpoint.maxHttpContentLength;
  final sniCertificates =
      template?.endpoint.sniCertificates ?? const <SniCertificate>[];
  int exponent = template?.endpoint.maxRawSocketSizeExponent ?? 16;
  final websocketPath = template?.endpoint.webSocketPath;

  if (template == null && settings.listeners.isNotEmpty) {
    final fallback = settings.listeners.first;
    final parts = fallback.endpoint.split(':');
    if (parts.isNotEmpty && parts.first.isNotEmpty) {
      host = parts.first;
    }
    if (parts.length > 1) {
      port = int.tryParse(parts[1]) ?? port;
    }
    exponent =
        fallback.options['max_rawsocket_size_exponent'] as int? ?? exponent;
  }

  final resolved = RouterListener(
    listenerId: listenerId,
    endpoint: Endpoint(
      host: host,
      port: port,
      tlsMode: tlsMode,
      idleTimeout: idleTimeout,
      handshakeTimeout: handshakeTimeout,
      maxHttpContentLength: maxHttp,
      maxRawSocketSizeExponent: exponent,
      webSocketPath: websocketPath,
      sniCertificates: sniCertificates,
    ),
    port: port,
    http3Port: template?.http3Port ?? 0,
  );
  registry[listenerId] = resolved;
  return resolved;
}

Future<void> sendAbort(
  SendPort bossPort,
  WorkerConnectionState state,
  int connectionId,
  String reason, {
  String? message,
  Map<String, Object?>? details,
  List<dynamic>? arguments,
  Map<String, Object?>? argumentsKeywords,
}) async {
  await _abortPendingAuthentication(state, reason: reason);
  state.phase = HandshakePhase.aborted;
  final serializer = state.serializer ?? NativeMessageSerializer.json;
  if (serializer == NativeMessageSerializer.flatbuffers) {
    state.flatBuffersProfile ??=
        const flatbuffers.FlatBuffersSessionProfile.router();
  }
  final abortDetails = <String, Object?>{};
  if (details != null && details.isNotEmpty) {
    abortDetails.addAll(details);
  }
  final abort = abort_msg.Abort(
    reason,
    details: abortDetails.isEmpty ? null : abortDetails,
    message: message,
    arguments: arguments,
    argumentsKeywords: argumentsKeywords,
  );
  await sendMessage(bossPort, connectionId, serializer, abort, state: state);
}

Future<void> sendMessage(
  SendPort bossPort,
  int connectionId,
  NativeMessageSerializer serializer,
  AbstractMessage message, {
  WorkerConnectionState? state,
  WorkerFrameBatch? frameBatch,
}) async {
  flatbuffers.FlatBuffersSessionProfile? nextProfile;
  final previousProfile = state?.flatBuffersProfile;
  final previousPhase = state?.phase;
  if (serializer == NativeMessageSerializer.flatbuffers) {
    final profile = state?.flatBuffersProfile;
    if (profile == null) {
      throw StateError('FlatBuffers connection profile is required');
    }
    nextProfile = profile.prepareOutgoing(message);
  }
  final changesProfile =
      nextProfile != null && !identical(nextProfile, state?.flatBuffersProfile);
  final acceptedReply = changesProfile ? ReceivePort() : null;
  try {
    sendWorkerMessagePayload(bossPort, serializer, message, {
      'type': 'worker_send',
      'connectionId': connectionId,
      if (acceptedReply != null) 'acceptedReply': acceptedReply.sendPort,
    }, frameBatch: frameBatch);
    if (acceptedReply != null) {
      final result = await acceptedReply.first.timeout(
        const Duration(seconds: 5),
      );
      if (result is! Map || result['accepted'] != true) {
        throw StateError('Native FlatBuffers enqueue rejected');
      }
    }
    if (nextProfile != null) {
      if (!identical(state!.flatBuffersProfile, previousProfile) ||
          state.phase != previousPhase) {
        throw StateError(
          'FlatBuffers connection changed before enqueue acceptance',
        );
      }
      state.flatBuffersProfile = nextProfile;
    }
  } finally {
    acceptedReply?.close();
  }
}

// Exact lengths prevent copying unused backing capacity through SendPort.
const _workerScratchByteLimit = 1024 * 1024;
const _workerScratchEntryLimit = 4;
final _workerFrameScratch = <int, Uint8List>{};
int _workerFrameScratchBytes = 0;
Map<String, int> get workerFrameScratchMetricsForTest => {
  'buffers': _workerFrameScratch.length,
  'bytes': _workerFrameScratchBytes,
};
Uint8List _workerFrameBuffer(int length) {
  final cached = _workerFrameScratch.remove(length);
  if (cached != null) {
    _workerFrameScratch[length] = cached;
    return cached;
  }
  if (length > _workerScratchByteLimit) return Uint8List(length);
  while (_workerFrameScratch.length >= _workerScratchEntryLimit ||
      _workerFrameScratchBytes + length > _workerScratchByteLimit) {
    final oldest = _workerFrameScratch.keys.first;
    _workerFrameScratchBytes -= _workerFrameScratch.remove(oldest)!.length;
  }
  final result = Uint8List(length);
  _workerFrameScratch[length] = result;
  _workerFrameScratchBytes += length;
  return result;
}

// One graph shares the same binary body across fan-out recipients. Flushes
// remain synchronous and bounded; no frame or native owner survives the command.
final class WorkerFrameBatch {
  // Only an isolate-private command graph may share JSON bodies. Callers must
  // keep those bodies unchanged until flush; ordinary callers retain snapshots.
  WorkerFrameBatch(this.target, {this.shareImmutableJsonBodies = false});
  final SendPort target;
  final bool shareImmutableJsonBodies;
  final _frames = <Map<String, Object?>>[];
  Uint8List? _jsonBody;
  Uint8List? _jsonEncoded;
  bool _jsonFrames = false;
  late final _sharedJsonSerializer = json_serializer.Serializer()
    ..installCanonicalBase64ByteEncoder(_encodeJsonBody);
  int _bytes = 0;
  static const _byteLimit = 1024 * 1024;
  static const _frameLimit = 64;

  /// Resolve each transferred body once at the receiving isolate boundary.
  /// Removing the transfer references also permits diagnostic forwarders.
  static void materialize(Map message) {
    if (message['transferredJsonBodies'] != true) return;
    final bodies = Map<TransferableTypedData, Uint8List>.identity();
    for (final value in message['messages'] as List) {
      final frame = value as Map;
      frame['fragments'] = <Uint8List>[
        for (final part in frame['fragments'] as List)
          if (part is TransferableTypedData)
            bodies.putIfAbsent(part, () => part.materialize().asUint8List())
          else
            part as Uint8List,
      ];
    }
    message.remove('transferredJsonBodies');
  }

  Uint8List _encodeJsonBody(Uint8List input) {
    if (identical(input, _jsonBody)) return _jsonEncoded!;
    final encoded = json_serializer.encodeBase64Bytes(input);
    _jsonBody = input;
    return _jsonEncoded = encoded;
  }

  List<Uint8List> _jsonFragments(event_msg.Event message) {
    // JSON's Base64 body differs from the original CBOR/FlatBuffers body.
    // Finish that graph before encoding, so its flush cannot invalidate the
    // JSON memo between encoding and adding the first JSON frame.
    if (_frames.isNotEmpty && !_jsonFrames) flush();
    return _sharedJsonSerializer.serializeFragments(message)!;
  }

  bool add(
    Map<String, Object?> envelope,
    List<Uint8List> fragments, {
    bool jsonFrame = false,
  }) {
    final length = fragments.fold<int>(0, (sum, part) => sum + part.length);
    if (length > _byteLimit) return false;
    if (_frames.isNotEmpty && _jsonFrames != jsonFrame) flush();
    if (_frames.length == _frameLimit || _bytes + length > _byteLimit) flush();
    _frames.add({...envelope, 'fragments': fragments});
    _bytes += length;
    _jsonFrames = jsonFrame;
    return true;
  }

  void flush() {
    final jsonFrames = _jsonFrames;
    _jsonBody = null;
    _jsonEncoded = null;
    _jsonFrames = false;
    if (_frames.isEmpty) return;
    if (jsonFrames) {
      final bodies = Map<Uint8List, TransferableTypedData>.identity();
      target.send({
        'type': 'worker_send_batch',
        'transferredJsonBodies': true,
        'messages': [
          for (final frame in _frames)
            {
              ...frame,
              'fragments': <Object>[
                for (final part in frame['fragments'] as List<Uint8List>)
                  if (part.length >= 16 * 1024)
                    bodies.putIfAbsent(
                      part,
                      () => TransferableTypedData.fromList([part]),
                    )
                  else
                    part,
              ],
            },
        ],
      });
    } else {
      target.send({'type': 'worker_send_batch', 'messages': _frames});
    }
    _frames.clear();
    _bytes = 0;
  }
}

void sendWorkerMessagePayload(
  SendPort target,
  NativeMessageSerializer serializer,
  AbstractMessage message,
  Map<String, Object?> envelope, {
  WorkerFrameBatch? frameBatch,
}) {
  if (frameBatch != null &&
      frameBatch.shareImmutableJsonBodies &&
      serializer == NativeMessageSerializer.json &&
      envelope['acceptedReply'] == null &&
      message is event_msg.Event &&
      message.details.pptScheme == null &&
      !message.hasLazyArguments &&
      !message.hasLazyArgumentsKeywords &&
      !message.hasDecodedPptPayload &&
      message.transparentBinaryPayload == null &&
      message.wireArgumentsKeywords == null) {
    final arguments = message.wireArguments;
    if (arguments?.length == 1 && arguments!.single is Uint8List) {
      final body = arguments.single as Uint8List;
      if (body.length >= 16 * 1024 &&
          body.length <= (WorkerFrameBatch._byteLimit ~/ 4) * 3 &&
          frameBatch.add(
            envelope,
            frameBatch._jsonFragments(message),
            jsonFrame: true,
          )) {
        return;
      }
    }
  }
  if (frameBatch != null &&
      serializer == NativeMessageSerializer.flatbuffers &&
      envelope['acceptedReply'] == null &&
      message is event_msg.Event &&
      message.details.pptScheme == null &&
      !message.hasLazyArguments &&
      !message.hasLazyArgumentsKeywords &&
      !message.hasDecodedPptPayload &&
      message.transparentBinaryPayload == null &&
      message.wireArgumentsKeywords == null) {
    final arguments = message.wireArguments;
    if (arguments?.length == 1 &&
        arguments!.single is Uint8List &&
        (arguments.single as Uint8List).length >= 16 * 1024 &&
        frameBatch.add(
          envelope,
          _flatBuffersSerializer.serializeTransportFragments(message),
        )) {
      return;
    }
  }
  frameBatch?.flush();
  if (message is event_msg.Event &&
      message.details.pptScheme == null &&
      !message.hasDecodedPptPayload &&
      message.transparentBinaryPayload == null &&
      (message.hasLazyArguments || message.hasLazyArgumentsKeywords) &&
      (message.debugEncodedArgumentsBytes?.length ?? 0) +
              (message.debugEncodedArgumentsKeywordsBytes?.length ?? 0) >=
          16 * 1024) {
    final fragments = switch (serializer) {
      NativeMessageSerializer.json
          when message.lazyPayloadEncoding == LazyPayloadEncoding.json =>
        _jsonSerializer.serializeLazyEventFragments(message),
      NativeMessageSerializer.cbor
          when message.lazyPayloadEncoding == LazyPayloadEncoding.cbor =>
        _cborSerializer.serializeEventFragments(message),
      _ => null,
    };
    if (fragments != null) {
      // Snapshot encoded payloads into the owned transfer without first
      // gathering a full managed frame or converting JSON through a String.
      target.send({
        ...envelope,
        'payload': TransferableTypedData.fromList(fragments),
      });
      return;
    }
  }
  if ((serializer == NativeMessageSerializer.cbor ||
          serializer == NativeMessageSerializer.json) &&
      message is event_msg.Event &&
      message.details.pptScheme == null &&
      !message.hasLazyArguments &&
      !message.hasLazyArgumentsKeywords &&
      !message.hasDecodedPptPayload &&
      message.transparentBinaryPayload == null &&
      message.wireArgumentsKeywords == null) {
    final arguments = message.wireArguments;
    if (arguments?.length == 1 &&
        arguments!.single is Uint8List &&
        (arguments.single as Uint8List).length >= 16 * 1024) {
      final fragments = serializer == NativeMessageSerializer.cbor
          ? _cborSerializer.serializeEventFragments(message)!
          : _jsonSerializer.serializeFragments(message)!;
      if (serializer == NativeMessageSerializer.json) {
        target.send({
          ...envelope,
          'payload': TransferableTypedData.fromList(fragments),
        });
        return;
      }
      if (frameBatch?.add(envelope, fragments) == true) return;
      final length = fragments.fold<int>(0, (sum, part) => sum + part.length);
      final output = _workerFrameBuffer(length);
      var offset = 0;
      for (final fragment in fragments) {
        output.setRange(offset, offset + fragment.length, fragment);
        offset += fragment.length;
      }
      // Mutable bytes are snapshotted before send returns, then reused.
      target.send({
        ...envelope,
        'payload': TransferableTypedData.fromList([output]),
      });
      return;
    }
  }
  final payload = encodeMessage(serializer, message);
  // Sending a large managed byte array copies it into the receiver's heap.
  // Transfer ownership instead so these short-lived frames stay external.
  target.send({
    ...envelope,
    'payload': payload.length >= 16 * 1024
        ? TransferableTypedData.fromList([payload])
        : payload,
  });
}

Uint8List encodeMessage(
  NativeMessageSerializer serializer,
  AbstractMessage message,
) {
  switch (serializer) {
    case NativeMessageSerializer.json:
      return utf8.encode(_jsonSerializer.serializeToString(message));
    case NativeMessageSerializer.messagePack:
      return _msgpackSerializer.serialize(message);
    case NativeMessageSerializer.cbor:
      return _cborSerializer.serialize(message);
    case NativeMessageSerializer.flatbuffers:
      final fragments = _flatBuffersSerializer.serializeTransportFragments(
        message,
      );
      final output = BytesBuilder(copy: false);
      for (final fragment in fragments) {
        output.add(fragment);
      }
      return output.takeBytes();
    default:
      throw UnsupportedError('Serializer ${serializer.name} not supported');
  }
}

NativeMessageSerializer? _serializerFromName(String name) {
  switch (name) {
    case 'json':
      return NativeMessageSerializer.json;
    case 'msgpack':
      return NativeMessageSerializer.messagePack;
    case 'cbor':
      return NativeMessageSerializer.cbor;
    case 'ubjson':
      return NativeMessageSerializer.ubjson;
    case 'flatbuffers':
      return NativeMessageSerializer.flatbuffers;
  }
  return null;
}

Future<int> allocateSessionId(SendPort? statePort) async {
  if (statePort == null) {
    return DateTime.now().microsecondsSinceEpoch;
  }
  final replyPort = ReceivePort();
  statePort.send(SessionAllocateIdCommand(replyPort: replyPort.sendPort));
  final id = await replyPort.first as int;
  replyPort.close();
  return id;
}

/// Default worker entry point that materialises native message handles in an
/// isolate and hands them over to the router once available.
void defaultRouterWorkerEntryPoint(Map<String, Object?> init) {
  _routerWorkerEntryPoint(init);
}

/// Default worker entry point that materialises native message handles in an
/// isolate and hands them over to the router once available.
void _routerWorkerEntryPoint(Map<String, Object?> init) {
  registerDefaultAuthenticators();

  final bossPort = init['bossPort'] as SendPort;
  final initialConnectionId = init['connectionId'] as int;
  final initialListenerId = init['listenerId'] as int;
  final libraryPath = init['libraryPath'] as String?;
  final SendPort? statePort = init['statePort'] as SendPort?;
  final settingsMap = init['settings'] as Map<String, Object?>?;
  final rawListener = init['listener'] as Map<String, Object?>?;

  final RouterSettings settings = settingsMap != null
      ? RouterSettingsCodec.fromMap(settingsMap)
      : RouterSettings(realms: const [], listeners: const [], metrics: null);
  _workerAuthorizationProviderCache = RealmAuthorizationProviderCache(settings);

  unawaited(RemoteWampDelegateRegistry.warmUpForSettings(settings));

  final decoder = NativeMessageHandleDecoder(libraryPath: libraryPath);
  final commandPort = ReceivePort();
  final Map<int, int> connections = initialConnectionId > 0
      ? <int, int>{initialConnectionId: initialListenerId}
      : <int, int>{};
  final RealmContextCache? realmContexts = statePort != null
      ? RealmContextCache(statePort: statePort)
      : null;

  final listeners = <int, RouterListener>{};
  final rawListeners = init['listeners'] as List<dynamic>?;
  if (rawListeners != null) {
    for (final raw in rawListeners) {
      final listener = decodeListener(raw as Map<String, Object?>);
      listeners[listener.listenerId] = listener;
    }
  }
  if (rawListener != null) {
    final listener = decodeListener(rawListener);
    listeners[listener.listenerId] = listener;
  }

  final connectionStates = <int, WorkerConnectionState>{};
  if (initialConnectionId > 0) {
    final initialListener = resolveListener(
      listeners,
      settings,
      initialListenerId,
    );
    final initialState = WorkerConnectionState(
      listener: initialListener,
      listenerSettings: lookupListenerSettings(settings, initialListener),
    );
    initialState.protocol =
        initialListener.settings?.primaryProtocol ?? ListenerProtocol.rawsocket;
    final Map<Object?, Object?>? initialMetadata = init['metadata'] is Map
        ? init['metadata'] as Map<Object?, Object?>
        : null;
    if (initialMetadata != null) {
      final protocol = initialMetadata['protocol'] as String?;
      if (protocol != null) {
        initialState.protocol = listenerProtocolFromString(protocol);
      }
      final wsProtocol = initialMetadata['websocketProtocol'] as String?;
      if (wsProtocol != null) {
        initialState.websocketProtocol = wsProtocol;
      }
      final wsSerializer = initialMetadata['websocketSerializer'] as String?;
      if (wsSerializer != null) {
        initialState.websocketSerializer = wsSerializer;
        initialState.serializer ??= _serializerFromName(wsSerializer);
      }
    }
    connectionStates[initialConnectionId] = initialState;
  }

  final workerId = Isolate.current.hashCode;

  bossPort.send({
    'type': 'worker_debug',
    'stage': 'start',
    'connectionId': initialConnectionId,
    'listenerId': initialListenerId,
    'libraryPath': libraryPath,
  });

  bossPort.send({
    'type': _workerEventRegister,
    'connectionId': initialConnectionId,
    'listenerId': initialListenerId,
    'commandPort': commandPort.sendPort,
    'statePort': statePort,
    'workerHash': workerId,
    'supportsMessageBatches': true,
  });
  bossPort.send({
    'type': _workerEventReady,
    'connectionId': initialConnectionId,
  });

  bool shuttingDown = false;

  Future<void> processMessage(
    int connectionId,
    int listenerId,
    int handle,
  ) async {
    final state = connectionStates.putIfAbsent(connectionId, () {
      final listener = resolveListener(listeners, settings, listenerId);
      return WorkerConnectionState(
        listener: listener,
        listenerSettings: lookupListenerSettings(settings, listener),
      );
    });
    if (state.protocol == null &&
        state.listenerSettings.primaryProtocol != null) {
      state.protocol = state.listenerSettings.primaryProtocol;
    }
    state.protocol ??=
        state.listener.settings?.primaryProtocol ?? ListenerProtocol.rawsocket;

    try {
      final incoming = decoder.materialize(handle);
      try {
        state.serializer ??= incoming.serializer;
        final message = incoming.message;
        if (message is Hello) {
          await _handleHello(
            bossPort,
            statePort,
            settings,
            state,
            message,
            connectionId,
            realmContexts,
            workerId,
          );
        } else if (message is authenticate_msg.Authenticate) {
          await _handleAuthenticate(
            bossPort,
            statePort,
            realmContexts,
            state,
            message,
            connectionId,
            workerId,
          );
        } else {
          if (state.serializer == NativeMessageSerializer.flatbuffers) {
            final profile =
                state.flatBuffersProfile ??
                const flatbuffers.FlatBuffersSessionProfile.router();
            state.flatBuffersProfile = profile.acceptIncoming(message);
          }
          await _handleSessionMessage(
            bossPort: bossPort,
            statePort: statePort,
            realmContexts: realmContexts,
            connectionStates: connectionStates,
            state: state,
            message: message,
            connectionId: connectionId,
            incomingMessage: incoming,
          );
        }
      } finally {
        incoming.dispose();
      }
    } catch (error, stackTrace) {
      bossPort.send({
        'type': _workerEventError,
        'connectionId': connectionId,
        'error': error.toString(),
        'stackTrace': stackTrace.toString(),
      });
    } finally {
      if (!shuttingDown) {
        bossPort.send({
          'type': _workerEventReady,
          'connectionId': connectionId,
        });
      }
    }
  }

  late final StreamSubscription<dynamic> subscription;
  subscription = commandPort.listen((dynamic raw) async {
    if (raw is! List || raw.isEmpty) {
      return;
    }
    final command = raw[0];
    if (command == _workerCmdProcess) {
      if (shuttingDown) {
        return;
      }
      final connectionId = raw[1] as int;
      final handle = raw[2] as int;
      final listenerId = connections[connectionId] ?? initialListenerId;
      unawaited(processMessage(connectionId, listenerId, handle));
    } else if (command == _workerCmdAddConnection) {
      final listenerId = raw[1] as int;
      final newConnectionId = raw[2] as int;
      final metadata = raw.length > 3 && raw[3] is Map
          ? raw[3] as Map<Object?, Object?>
          : null;
      connections[newConnectionId] = listenerId;
      final listener = resolveListener(listeners, settings, listenerId);
      connectionStates[newConnectionId] = WorkerConnectionState(
        listener: listener,
        listenerSettings: lookupListenerSettings(settings, listener),
      );
      final state = connectionStates[newConnectionId];
      if (metadata != null && state != null) {
        final protocol = metadata['protocol'] as String?;
        if (protocol != null) {
          state.protocol = listenerProtocolFromString(protocol);
        }
        final wsProtocol = metadata['websocketProtocol'] as String?;
        if (wsProtocol != null) {
          state.websocketProtocol = wsProtocol;
        }
        final wsSerializer = metadata['websocketSerializer'] as String?;
        if (wsSerializer != null) {
          state.websocketSerializer = wsSerializer;
          state.serializer ??= _serializerFromName(wsSerializer);
        }
      }
      bossPort.send({
        'type': _workerEventConnectionAdded,
        'connectionId': newConnectionId,
        'listenerId': listenerId,
        if (state?.protocol != null)
          'protocol': listenerProtocolToString(state!.protocol!),
        if (state?.websocketProtocol != null)
          'websocketProtocol': state!.websocketProtocol,
        if (state?.websocketSerializer != null)
          'websocketSerializer': state!.websocketSerializer,
      });
    } else if (command == _workerCmdRemoveConnection) {
      final removeId = raw[1] as int;
      await _handleConnectionRemoval(
        connectionId: removeId,
        connections: connections,
        connectionStates: connectionStates,
        statePort: statePort,
        realmContexts: realmContexts,
      );
      bossPort.send({
        'type': _workerEventConnectionRemoved,
        'connectionId': removeId,
      });
    } else if (command == _workerCmdSendMessage) {
      final connectionId = raw[1] as int;
      final AbstractMessage message = raw[2] as AbstractMessage;
      final state = connectionStates[connectionId];
      if (state == null) {
        return;
      }
      final serializer = state.serializer ?? NativeMessageSerializer.json;
      await sendMessage(
        bossPort,
        connectionId,
        serializer,
        message,
        state: state,
      );
    } else if (command == _workerCmdSendMessages) {
      final frameBatch = WorkerFrameBatch(
        bossPort,
        shareImmutableJsonBodies: true,
      );
      for (final rawMessage in raw[1] as List) {
        final connectionId = rawMessage[0] as int;
        final state = connectionStates[connectionId];
        if (state == null) continue;
        try {
          await sendMessage(
            bossPort,
            connectionId,
            state.serializer ?? NativeMessageSerializer.json,
            rawMessage[1] as AbstractMessage,
            state: state,
            frameBatch: frameBatch,
          );
        } catch (error, stackTrace) {
          frameBatch.flush();
          bossPort.send({
            'type': _workerEventError,
            'connectionId': connectionId,
            'error': error.toString(),
            'stackTrace': stackTrace.toString(),
          });
        }
      }
      frameBatch.flush();
    } else if (command == _workerCmdDrainConnections) {
      final reason = raw.length > 1 && raw[1] is String
          ? raw[1] as String
          : 'wamp.close.system_shutdown';
      final connectionIds = connectionStates.keys.toList(growable: false);
      for (final targetConnectionId in connectionIds) {
        final targetState = connectionStates[targetConnectionId];
        if (targetState == null) {
          continue;
        }
        connections.remove(targetConnectionId);
        try {
          await _handleGoodbye(
            bossPort: bossPort,
            statePort: statePort,
            realmContexts: realmContexts,
            state: targetState,
            connectionId: targetConnectionId,
            reason: reason,
          );
        } catch (error, stackTrace) {
          bossPort.send({
            'type': _workerEventError,
            'connectionId': targetConnectionId,
            'error': error.toString(),
            'stackTrace': stackTrace.toString(),
          });
        } finally {
          connectionStates.remove(targetConnectionId);
          bossPort.send({
            'type': _workerEventConnectionRemoved,
            'connectionId': targetConnectionId,
          });
        }
      }
      bossPort.send({'type': _workerEventDrained, 'workerHash': workerId});
    } else if (command == _workerCmdShutdown) {
      if (shuttingDown) {
        return;
      }
      shuttingDown = true;
      subscription.cancel();
      commandPort.close();
      bossPort.send({
        'type': _workerEventShutdown,
        'connectionId': initialConnectionId,
      });
    }
  });
}

@visibleForTesting
Future<void> handleRemoveConnectionForTest({
  required int connectionId,
  required Map<int, int> connections,
  required Map<int, WorkerConnectionState> connectionStates,
  required SendPort? statePort,
  required RealmContextCache? realmContexts,
}) async {
  await _handleConnectionRemoval(
    connectionId: connectionId,
    connections: connections,
    connectionStates: connectionStates,
    statePort: statePort,
    realmContexts: realmContexts,
  );
}

Future<void> _handleConnectionRemoval({
  required int connectionId,
  required Map<int, int> connections,
  required Map<int, WorkerConnectionState> connectionStates,
  required SendPort? statePort,
  required RealmContextCache? realmContexts,
}) async {
  connections.remove(connectionId);
  final state = connectionStates.remove(connectionId);
  if (state != null) {
    await _closeSession(
      statePort: statePort,
      realmContexts: realmContexts,
      state: state,
    );
  }
}
