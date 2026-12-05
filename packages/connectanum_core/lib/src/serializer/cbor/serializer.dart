import 'dart:typed_data';
import 'dart:isolate';

import 'package:cbor/cbor.dart';
import 'package:connectanum_core/connectanum_core.dart';
import 'package:logging/logging.dart';

import '../limits.dart';

/// This is a serializer for msgpack messages.
/// It is used to initialize an [AbstractTransport] object.
class Serializer extends AbstractSerializer {
  static final Logger _logger = Logger('Connectanum.Serializer');
  static final Uint8List _emptyListBytes = Uint8List.fromList(
    cbor.encode(CborValue(const [])),
  );
  static final Uint8List _pptArgsKeyBytes = Uint8List.fromList(
    cbor.encode(CborValue('args')),
  );
  static final Uint8List _pptKwargsKeyBytes = Uint8List.fromList(
    cbor.encode(CborValue('kwargs')),
  );
  static final Uint8List _nullBytes = Uint8List.fromList(
    cbor.encode(CborValue(null)),
  );
  static const Set<String> _invocationDetailKeys = {
    'caller',
    'procedure',
    'progress',
    'receive_progress',
    'timeout',
    'ppt_scheme',
    'ppt_serializer',
    'ppt_cipher',
    'ppt_keyid',
  };
  static const Set<String> _resultDetailKeys = {
    'progress',
    'ppt_scheme',
    'ppt_serializer',
    'ppt_cipher',
    'ppt_keyid',
  };
  static const Set<String> _eventDetailKeys = {
    'publisher',
    'trustlevel',
    'topic',
    'ppt_scheme',
    'ppt_serializer',
    'ppt_cipher',
    'ppt_keyid',
  };
  static const Set<String> _callOptionKeys = {
    'progress',
    'receive_progress',
    'timeout',
    'disclose_me',
    'ppt_scheme',
    'ppt_serializer',
    'ppt_cipher',
    'ppt_keyid',
  };
  static const Set<String> _publishOptionKeys = {
    'acknowledge',
    'exclude',
    'exclude_authid',
    'exclude_authrole',
    'eligible',
    'eligible_authid',
    'eligible_authrole',
    'exclude_me',
    'disclose_me',
    'retain',
    'ppt_scheme',
    'ppt_serializer',
    'ppt_cipher',
    'ppt_keyid',
  };
  static const Set<String> _registerOptionKeys = {
    'disclose_caller',
    'match',
    'invoke',
    'forward_timeout',
  };
  static const Set<String> _subscribeOptionKeys = {
    'match',
    'meta_topic',
    'get_retained',
  };
  static const Set<String> _yieldOptionKeys = {
    'progress',
    'ppt_scheme',
    'ppt_serializer',
    'ppt_cipher',
    'ppt_keyid',
  };

  @override
  AbstractMessage? deserialize(Uint8List? message) {
    if (message == null) {
      return null;
    }
    if (_readCborArrayHeader(message, 0) == null) {
      _validateCompleteCborValue(message);
    }
    final fastPathMessage = _deserializeFastPathMessage(message);
    if (fastPathMessage != null) {
      return fastPathMessage;
    }
    final decodedMessage = cbor.decode(message.toList());
    if (decodedMessage is CborList) {
      validateWampMessageFieldCount(decodedMessage.length);
      if (decodedMessage.isEmpty) {
        throw const FormatException('WAMP message must not be empty');
      }
      final cborMessageId = decodedMessage[0];
      if (cborMessageId is CborInt) {
        final messageId = cborMessageId.toInt();
        if (messageId != MessageTypes.codePublish ||
            decodedMessage.length < 4) {
          validateWampMessageMinimumFieldCount(
            messageId,
            decodedMessage.length,
          );
        }
        if (messageId == MessageTypes.codeAbort && decodedMessage.length == 3) {
          return Abort(
            (decodedMessage[2] as CborString).toString(),
            message:
                decodedMessage[1] is CborMap &&
                    (decodedMessage[1] as CborMap)[CborString('message')] !=
                        null
                ? ((decodedMessage[1] as CborMap)[CborString('message')]
                          as CborString)
                      .toString()
                : null,
          );
        }
        if (messageId == MessageTypes.codeChallenge &&
            decodedMessage.length == 3) {
          final extraMap = _cborMapToStringMap(decodedMessage[2] as CborMap);
          return Challenge(
            (decodedMessage[1] as CborString).toString(),
            Extra.fromMap(extraMap),
          );
        }
        if (messageId == MessageTypes.codeHello && decodedMessage.length == 3) {
          return Hello(
            (decodedMessage[1] as CborString?)?.toString(),
            _decodeDetailsMap(
              _cborMapToStringMap(decodedMessage[2] as CborMap),
            ),
          );
        }
        if (messageId == MessageTypes.codeAuthenticate &&
            decodedMessage.length == 3) {
          final extra = decodedMessage[2];
          if (extra is! CborMap ||
              extra.keys.any((key) => key is! CborString)) {
            throw const FormatException(
              'AUTHENTICATE.Extra must be a dictionary with string keys',
            );
          }
          return Authenticate(
            signature: (decodedMessage[1] as CborString?)?.toString(),
          )..extra = Map<String, Object?>.from(_cborMapToStringMap(extra));
        }
        if (messageId == MessageTypes.codeWelcome &&
            decodedMessage.length == 3) {
          return Welcome(
            (decodedMessage[1] as CborInt).toInt(),
            _decodeDetailsMap(
              _cborMapToStringMap(decodedMessage[2] as CborMap),
            ),
          );
        }
        if (messageId == MessageTypes.codeRegister &&
            decodedMessage.length == 4) {
          return Register(
            (decodedMessage[1] as CborInt).toInt(),
            (decodedMessage[3] as CborString).toString(),
            options: _decodeRegisterOptions(
              _decodeRequiredOptionsMap(decodedMessage[2], 'REGISTER'),
            ),
          );
        }
        if (messageId == MessageTypes.codeUnregister &&
            decodedMessage.length == 3) {
          return Unregister(
            (decodedMessage[1] as CborInt).toInt(),
            (decodedMessage[2] as CborInt).toInt(),
          );
        }
        if (messageId == MessageTypes.codeCall && decodedMessage.length >= 4) {
          return _addPayload(
            Call(
              (decodedMessage[1] as CborInt).toInt(),
              (decodedMessage[3] as CborString).toString(),
              options: _decodeCallOptions(
                _decodeRequiredOptionsMap(decodedMessage[2], 'CALL'),
              ),
            ),
            decodedMessage,
            4,
          );
        }
        if (messageId == MessageTypes.codeYield && decodedMessage.length >= 2) {
          return _addPayload(
            Yield(
              (decodedMessage[1] as CborInt).toInt(),
              options: _decodeYieldOptions(
                _decodeRequiredOptionsMap(decodedMessage[2], 'YIELD'),
              ),
            ),
            decodedMessage,
            3,
          );
        }
        if (messageId == MessageTypes.codePublish &&
            decodedMessage.length >= 4) {
          return _addPayload(
            Publish(
              (decodedMessage[1] as CborInt).toInt(),
              (decodedMessage[3] as CborString).toString(),
              options: _decodePublishOptions(
                _decodeRequiredOptionsMap(decodedMessage[2], 'PUBLISH'),
              ),
            ),
            decodedMessage,
            4,
          );
        }
        if (messageId == MessageTypes.codeInterrupt &&
            decodedMessage.length >= 2) {
          final optionsMap = _decodeRequiredOptionsMap(
            decodedMessage[2],
            'INTERRUPT',
          );
          final options = InterruptOptions()
            ..mode = optionsMap['mode'] as String?;
          return Interrupt(
            (decodedMessage[1] as CborInt).toInt(),
            options: options,
          );
        }
        if (messageId == MessageTypes.codeCancel &&
            decodedMessage.length >= 2) {
          final optionsMap = _decodeRequiredOptionsMap(
            decodedMessage[2],
            'CANCEL',
          );
          final options = CancelOptions()..mode = optionsMap['mode'] as String?;
          return Cancel(
            (decodedMessage[1] as CborInt).toInt(),
            options: options,
          );
        }
        if (messageId == MessageTypes.codeRegistered &&
            decodedMessage.length == 3) {
          return Registered(
            (decodedMessage[1] as CborInt).toInt(),
            (decodedMessage[2] as CborInt).toInt(),
          );
        }
        if (messageId == MessageTypes.codeUnregistered &&
            decodedMessage.length == 2) {
          return Unregistered((decodedMessage[1] as CborInt).toInt());
        }
        if (messageId == MessageTypes.codeInvocation &&
            decodedMessage.length > 3) {
          final detailsMap = _cborMapToStringMap(decodedMessage[3] as CborMap);
          final caller = decodeOptionalWampId(
            detailsMap,
            'caller',
            'INVOCATION.Details.caller',
          );
          detailsMap.remove('caller');
          decodeOptionalWampNonNegativeInteger(
            detailsMap,
            'trustlevel',
            'INVOCATION.Details.trustlevel',
          );
          final procedureValue = detailsMap.remove('procedure');
          final String? procedure = procedureValue as String?;
          final progressValue = detailsMap.remove('progress');
          final bool? progress = progressValue as bool?;
          final receiveProgressValue = detailsMap.remove('receive_progress');
          final bool? receiveProgress = receiveProgressValue as bool?;
          final timeout = decodeOptionalWampNonNegativeInteger(
            detailsMap,
            'timeout',
            'INVOCATION.Details.timeout',
          );
          detailsMap.remove('timeout');
          final pptSchemeValue = detailsMap.remove('ppt_scheme');
          final String? pptScheme = pptSchemeValue as String?;
          final pptSerializerValue = detailsMap.remove('ppt_serializer');
          final String? pptSerializer = pptSerializerValue as String?;
          final pptCipherValue = detailsMap.remove('ppt_cipher');
          final String? pptCipher = pptCipherValue as String?;
          final pptKeyIdValue = detailsMap.remove('ppt_keyid');
          final String? pptKeyId = pptKeyIdValue as String?;
          return _addPayload(
            Invocation(
              (decodedMessage[1] as CborInt).toInt(),
              (decodedMessage[2] as CborInt).toInt(),
              InvocationDetails(
                  caller,
                  procedure,
                  receiveProgress,
                  pptScheme,
                  pptSerializer,
                  pptCipher,
                  pptKeyId,
                  detailsMap,
                )
                ..progress = progress
                ..timeout = timeout,
            ),
            decodedMessage,
            4,
          );
        }
        if (messageId == MessageTypes.codeResult && decodedMessage.length > 2) {
          final detailsMap = _cborMapToStringMap(decodedMessage[2] as CborMap);
          final progressValue = detailsMap.remove('progress');
          final bool? progress = progressValue as bool?;
          final pptSchemeValue = detailsMap.remove('ppt_scheme');
          final String? pptScheme = pptSchemeValue as String?;
          final pptSerializerValue = detailsMap.remove('ppt_serializer');
          final String? pptSerializer = pptSerializerValue as String?;
          final pptCipherValue = detailsMap.remove('ppt_cipher');
          final String? pptCipher = pptCipherValue as String?;
          final pptKeyIdValue = detailsMap.remove('ppt_keyid');
          final String? pptKeyId = pptKeyIdValue as String?;
          return _addPayload(
            Result(
              (decodedMessage[1] as CborInt).toInt(),
              ResultDetails(
                progress: progress,
                pptScheme: pptScheme,
                pptSerializer: pptSerializer,
                pptCipher: pptCipher,
                pptKeyId: pptKeyId,
                custom: detailsMap,
              ),
            ),
            decodedMessage,
            3,
          );
        }
        if (messageId == MessageTypes.codePublished &&
            decodedMessage.length == 3) {
          return Published(
            (decodedMessage[1] as CborInt).toInt(),
            (decodedMessage[2] as CborInt).toInt(),
          );
        }
        if (messageId == MessageTypes.codeSubscribed &&
            decodedMessage.length == 3) {
          return Subscribed(
            (decodedMessage[1] as CborInt).toInt(),
            (decodedMessage[2] as CborInt).toInt(),
          );
        }
        if (messageId == MessageTypes.codeSubscribe &&
            decodedMessage.length == 4) {
          return Subscribe(
            (decodedMessage[1] as CborInt).toInt(),
            (decodedMessage[3] as CborString).toString(),
            options: _decodeSubscribeOptions(
              _decodeRequiredOptionsMap(decodedMessage[2], 'SUBSCRIBE'),
            ),
          );
        }
        if (messageId == MessageTypes.codeUnsubscribe &&
            decodedMessage.length == 3) {
          return Unsubscribe(
            (decodedMessage[1] as CborInt).toInt(),
            (decodedMessage[2] as CborInt).toInt(),
          );
        }
        if (messageId == MessageTypes.codeUnsubscribed &&
            decodedMessage.length > 1) {
          return Unsubscribed(
            (decodedMessage[1] as CborInt).toInt(),
            decodedMessage.length == 2
                ? null
                : UnsubscribedDetails(
                    (decodedMessage[2] as CborMap)[CborString(
                              'subscription',
                            )] ==
                            null
                        ? null
                        : ((decodedMessage[2] as CborMap)[CborString(
                                    'subscription',
                                  )]
                                  as CborInt)
                              .toInt(),
                    (decodedMessage[2] as CborMap)[CborString('reason')] == null
                        ? null
                        : ((decodedMessage[2] as CborMap)[CborString('reason')]
                                  as CborString)
                              .toString(),
                  ),
          );
        }
        if (messageId == MessageTypes.codeEvent && decodedMessage.length > 3) {
          final detailsMap = _cborMapToStringMap(decodedMessage[3] as CborMap);
          final publisher = decodeOptionalWampId(
            detailsMap,
            'publisher',
            'EVENT.Details.publisher',
          );
          detailsMap.remove('publisher');
          final trustLevel = decodeOptionalWampNonNegativeInteger(
            detailsMap,
            'trustlevel',
            'EVENT.Details.trustlevel',
          );
          detailsMap.remove('trustlevel');
          final topicValue = detailsMap.remove('topic');
          final String? topic = topicValue as String?;
          final pptSchemeValue = detailsMap.remove('ppt_scheme');
          final String? pptScheme = pptSchemeValue as String?;
          final pptSerializerValue = detailsMap.remove('ppt_serializer');
          final String? pptSerializer = pptSerializerValue as String?;
          final pptCipherValue = detailsMap.remove('ppt_cipher');
          final String? pptCipher = pptCipherValue as String?;
          final pptKeyIdValue = detailsMap.remove('ppt_keyid');
          final String? pptKeyId = pptKeyIdValue as String?;
          return _addPayload(
            Event(
              (decodedMessage[1] as CborInt).toInt(),
              (decodedMessage[2] as CborInt).toInt(),
              EventDetails(
                publisher: publisher,
                trustlevel: trustLevel,
                topic: topic,
                pptScheme: pptScheme,
                pptSerializer: pptSerializer,
                pptCipher: pptCipher,
                pptKeyid: pptKeyId,
                custom: detailsMap,
              ),
            ),
            decodedMessage,
            4,
          );
        }
        if (messageId == MessageTypes.codeError && decodedMessage.length > 4) {
          return _addPayload(
            Error(
              (decodedMessage[1] as CborInt).toInt(),
              (decodedMessage[2] as CborInt).toInt(),
              Map<String, Object>.from(
                (decodedMessage[3] as CborMap).toObject() as Map,
              ),
              (decodedMessage[4] as CborString).toString(),
            ),
            decodedMessage,
            5,
          );
        }
        if (messageId == MessageTypes.codeGoodbye) {
          return Goodbye(
            decodedMessage.length == 1
                ? null
                : GoodbyeMessage(
                    (decodedMessage[1] as CborMap)[CborString('message')] ==
                            null
                        ? null
                        : ((decodedMessage[1] as CborMap)[CborString('message')]
                                  as CborString)
                              .toString(),
                  ),
            (decodedMessage[2] as CborString).toString(),
          );
        }
      }
    }
    _logger.shout(
      'Could not deserialize CBOR WAMP message (${message.length} bytes)',
    );
    // TODO respond with an error
    return null;
  }

  AbstractMessageWithPayload _addPayload(
    AbstractMessageWithPayload message,
    List<dynamic> messageData,
    argumentsOffset,
  ) {
    if (messageData.length >= argumentsOffset + 1) {
      final arguments = messageData[argumentsOffset];
      if (arguments is CborBytes) {
        message.transparentBinaryPayload = Uint8List.fromList(arguments.bytes);
      } else if (arguments is CborList) {
        message.arguments = _cborListToDart(arguments);
      } else {
        throw const FormatException(
          'CBOR arguments must be a list or binary value',
        );
      }
    }
    if (messageData.length >= argumentsOffset + 2) {
      final argumentsKeywords = messageData[argumentsOffset + 1];
      if (argumentsKeywords is! CborMap) {
        throw const FormatException(
          'CBOR keyword arguments must be a map',
        );
      }
      var valid = true;
      argumentsKeywords.forEach((key, _) {
        if (_cborValueToDart(key) is! String) {
          valid = false;
        }
      });
      if (!valid) {
        throw const FormatException(
          'CBOR keyword arguments must use string keys',
        );
      }
      message.argumentsKeywords = _cborMapToStringMap(argumentsKeywords);
    }
    return message;
  }

  AbstractMessage? _deserializeFastPathMessage(Uint8List message) {
    final ranges = _parseCborTopLevelRanges(message);
    if (ranges == null || ranges.isEmpty) {
      return null;
    }
    final messageId = _decodeCborIntFragment(_sliceRange(message, ranges[0]));
    if (messageId == MessageTypes.codeAbort) {
      if (ranges.length < 3) {
        return null;
      }
      return Abort(
        _decodeCborStringFragment(_sliceRange(message, ranges[2])),
        message: _decodeAbortDetailMap(
          _decodeCborDetailMap(_sliceRange(message, ranges[1])),
        ),
      );
    }
    if (messageId == MessageTypes.codeChallenge) {
      if (ranges.length < 3) {
        return null;
      }
      return Challenge(
        _decodeCborStringFragment(_sliceRange(message, ranges[1])),
        _decodeChallengeExtraDetailMap(
          _decodeCborDetailMap(_sliceRange(message, ranges[2])),
        ),
      );
    }
    if (messageId == MessageTypes.codeWelcome) {
      if (ranges.length < 3) {
        return null;
      }
      return Welcome(
        _decodeCborIntFragment(_sliceRange(message, ranges[1])),
        _decodeWelcomeDetailMap(
          _decodeCborDetailMap(_sliceRange(message, ranges[2])),
        ),
      );
    }
    if (messageId == MessageTypes.codeRegistered) {
      if (ranges.length < 3) {
        return null;
      }
      return Registered(
        _decodeCborIntFragment(_sliceRange(message, ranges[1])),
        _decodeCborIntFragment(_sliceRange(message, ranges[2])),
      );
    }
    if (messageId == MessageTypes.codeUnregistered) {
      if (ranges.length < 2) {
        return null;
      }
      return Unregistered(
        _decodeCborIntFragment(_sliceRange(message, ranges[1])),
      );
    }
    if (messageId == MessageTypes.codeInvocation) {
      if (ranges.length < 4) {
        return null;
      }
      final detailsMap = _decodeCborDetailMap(_sliceRange(message, ranges[3]));
      decodeOptionalWampNonNegativeInteger(
        detailsMap,
        'trustlevel',
        'INVOCATION.Details.trustlevel',
      );
      final invocation = Invocation(
        _decodeCborIntFragment(_sliceRange(message, ranges[1])),
        _decodeCborIntFragment(_sliceRange(message, ranges[2])),
        InvocationDetails(
            decodeOptionalWampId(
              detailsMap,
              'caller',
              'INVOCATION.Details.caller',
            ),
            detailsMap['procedure'] as String?,
            detailsMap['receive_progress'] as bool?,
            detailsMap['ppt_scheme'] as String?,
            detailsMap['ppt_serializer'] as String?,
            detailsMap['ppt_cipher'] as String?,
            detailsMap['ppt_keyid'] as String?,
            _extractCustomCborDetails(detailsMap, _invocationDetailKeys),
          )
          ..progress = detailsMap['progress'] as bool?
          ..timeout = decodeOptionalWampNonNegativeInteger(
            detailsMap,
            'timeout',
            'INVOCATION.Details.timeout',
          ),
      );
      _setLazyCborPayload(invocation, message, ranges, 4);
      return invocation;
    }
    if (messageId == MessageTypes.codeResult) {
      if (ranges.length < 3) {
        return null;
      }
      final detailsMap = _decodeCborDetailMap(_sliceRange(message, ranges[2]));
      final result = Result(
        _decodeCborIntFragment(_sliceRange(message, ranges[1])),
        ResultDetails(
          progress: detailsMap['progress'] as bool?,
          pptScheme: detailsMap['ppt_scheme'] as String?,
          pptSerializer: detailsMap['ppt_serializer'] as String?,
          pptCipher: detailsMap['ppt_cipher'] as String?,
          pptKeyId: detailsMap['ppt_keyid'] as String?,
          custom: _extractCustomCborDetails(detailsMap, _resultDetailKeys),
        ),
      );
      _setLazyCborPayload(result, message, ranges, 3);
      return result;
    }
    if (messageId == MessageTypes.codeEvent) {
      if (ranges.length < 4) {
        return null;
      }
      final detailsMap = _decodeCborDetailMap(_sliceRange(message, ranges[3]));
      final event = Event(
        _decodeCborIntFragment(_sliceRange(message, ranges[1])),
        _decodeCborIntFragment(_sliceRange(message, ranges[2])),
        EventDetails(
          publisher: decodeOptionalWampId(
            detailsMap,
            'publisher',
            'EVENT.Details.publisher',
          ),
          trustlevel: decodeOptionalWampNonNegativeInteger(
            detailsMap,
            'trustlevel',
            'EVENT.Details.trustlevel',
          ),
          topic: detailsMap['topic'] as String?,
          pptScheme: detailsMap['ppt_scheme'] as String?,
          pptSerializer: detailsMap['ppt_serializer'] as String?,
          pptCipher: detailsMap['ppt_cipher'] as String?,
          pptKeyid: detailsMap['ppt_keyid'] as String?,
          custom: _extractCustomCborDetails(detailsMap, _eventDetailKeys),
        ),
      );
      _setLazyCborPayload(event, message, ranges, 4);
      return event;
    }
    if (messageId == MessageTypes.codeError) {
      if (ranges.length < 5) {
        return null;
      }
      final error = Error(
        _decodeCborIntFragment(_sliceRange(message, ranges[1])),
        _decodeCborIntFragment(_sliceRange(message, ranges[2])),
        Map<String, Object>.from(
          _decodeCborDetailMap(_sliceRange(message, ranges[3])),
        ),
        _decodeCborStringFragment(_sliceRange(message, ranges[4])),
      );
      _setLazyCborPayload(error, message, ranges, 5);
      return error;
    }
    if (messageId == MessageTypes.codePublished) {
      if (ranges.length < 3) {
        return null;
      }
      return Published(
        _decodeCborIntFragment(_sliceRange(message, ranges[1])),
        _decodeCborIntFragment(_sliceRange(message, ranges[2])),
      );
    }
    if (messageId == MessageTypes.codeSubscribed) {
      if (ranges.length < 3) {
        return null;
      }
      return Subscribed(
        _decodeCborIntFragment(_sliceRange(message, ranges[1])),
        _decodeCborIntFragment(_sliceRange(message, ranges[2])),
      );
    }
    if (messageId == MessageTypes.codeUnsubscribed) {
      if (ranges.length < 2) {
        return null;
      }
      return Unsubscribed(
        _decodeCborIntFragment(_sliceRange(message, ranges[1])),
        ranges.length < 3
            ? null
            : _decodeUnsubscribedDetailMap(
                _decodeCborDetailMap(_sliceRange(message, ranges[2])),
              ),
      );
    }
    if (messageId == MessageTypes.codeGoodbye) {
      if (ranges.length < 3) {
        return null;
      }
      return Goodbye(
        _decodeGoodbyeDetailMap(
          _decodeCborDetailMap(_sliceRange(message, ranges[1])),
        ),
        _decodeCborStringFragment(_sliceRange(message, ranges[2])),
      );
    }
    return null;
  }

  String? _decodeAbortDetailMap(Map<String, dynamic> detailsMap) {
    return detailsMap['message'] as String?;
  }

  Extra _decodeChallengeExtraDetailMap(Map<String, dynamic> detailsMap) {
    return Extra.fromMap(detailsMap);
  }

  Details _decodeDetailsMap(Map<String, dynamic> detailsMap) {
    final details = Details();
    details.setLazyFieldsLoader(() => Map<String, dynamic>.from(detailsMap));
    return details;
  }

  RegisterOptions? _decodeRegisterOptions(Map<String, dynamic>? optionsMap) {
    if (optionsMap == null || optionsMap.isEmpty) {
      return null;
    }
    final custom = _copyWithoutKeys(optionsMap, _registerOptionKeys);
    return RegisterOptions(
      discloseCaller: optionsMap['disclose_caller'] as bool?,
      match: optionsMap['match'] as String?,
      invoke: optionsMap['invoke'] as String?,
      forwardTimeout: optionsMap['forward_timeout'] as bool?,
      custom: custom.isEmpty ? null : custom,
    );
  }

  CallOptions? _decodeCallOptions(Map<String, dynamic>? optionsMap) {
    if (optionsMap == null || optionsMap.isEmpty) {
      return null;
    }
    final custom = _copyWithoutKeys(optionsMap, _callOptionKeys);
    return CallOptions(
      progress: optionsMap['progress'] as bool?,
      receiveProgress: optionsMap['receive_progress'] as bool?,
      timeout: decodeOptionalWampNonNegativeInteger(
        optionsMap,
        'timeout',
        'CALL.Options.timeout',
      ),
      discloseMe: optionsMap['disclose_me'] as bool?,
      pptScheme: optionsMap['ppt_scheme'] as String?,
      pptSerializer: optionsMap['ppt_serializer'] as String?,
      pptCipher: optionsMap['ppt_cipher'] as String?,
      pptKeyId: optionsMap['ppt_keyid'] as String?,
      custom: custom.isEmpty ? null : custom,
    );
  }

  YieldOptions? _decodeYieldOptions(Map<String, dynamic>? optionsMap) {
    if (optionsMap == null || optionsMap.isEmpty) {
      return null;
    }
    final custom = _copyWithoutKeys(optionsMap, _yieldOptionKeys);
    return YieldOptions(
      progress: optionsMap['progress'] as bool?,
      pptScheme: optionsMap['ppt_scheme'] as String?,
      pptSerializer: optionsMap['ppt_serializer'] as String?,
      pptCipher: optionsMap['ppt_cipher'] as String?,
      pptKeyId: optionsMap['ppt_keyid'] as String?,
      custom: custom.isEmpty ? null : custom,
    );
  }

  @pragma('vm:prefer-inline')
  PublishOptions? _decodePublishOptions(Map<String, dynamic>? optionsMap) {
    if (optionsMap == null || optionsMap.isEmpty) {
      return null;
    }
    return _decodeNonEmptyPublishOptions(optionsMap);
  }

  @pragma('vm:never-inline')
  PublishOptions _decodeNonEmptyPublishOptions(
    Map<String, dynamic> optionsMap,
  ) {
    final custom = _copyWithoutKeys(optionsMap, _publishOptionKeys);
    return PublishOptions(
      acknowledge: optionsMap['acknowledge'] as bool?,
      exclude: decodeOptionalWampIdList(optionsMap, 'exclude'),
      excludeAuthId: decodeOptionalWampStringList(optionsMap, 'exclude_authid'),
      excludeAuthRole: decodeOptionalWampStringList(
        optionsMap,
        'exclude_authrole',
      ),
      eligible: decodeOptionalWampIdList(optionsMap, 'eligible'),
      eligibleAuthId: decodeOptionalWampStringList(
        optionsMap,
        'eligible_authid',
      ),
      eligibleAuthRole: decodeOptionalWampStringList(
        optionsMap,
        'eligible_authrole',
      ),
      excludeMe: optionsMap['exclude_me'] as bool?,
      discloseMe: optionsMap['disclose_me'] as bool?,
      retain: optionsMap['retain'] as bool?,
      pptScheme: optionsMap['ppt_scheme'] as String?,
      pptSerializer: optionsMap['ppt_serializer'] as String?,
      pptCipher: optionsMap['ppt_cipher'] as String?,
      pptKeyId: optionsMap['ppt_keyid'] as String?,
      custom: custom.isEmpty ? null : custom,
    );
  }

  SubscribeOptions? _decodeSubscribeOptions(Map<String, dynamic>? optionsMap) {
    if (optionsMap == null || optionsMap.isEmpty) {
      return null;
    }
    final custom = _copyWithoutKeys(optionsMap, _subscribeOptionKeys);
    return SubscribeOptions(
      match: optionsMap['match'] as String?,
      metaTopic: optionsMap['meta_topic'] as String?,
      getRetained: optionsMap['get_retained'] as bool?,
      custom: custom.isEmpty ? null : custom,
    );
  }

  Map<String, dynamic> _copyWithoutKeys(
    Map<String, dynamic> map,
    Set<String> keys,
  ) {
    final custom = Map<String, dynamic>.from(map);
    custom.removeWhere((key, _) => keys.contains(key));
    return custom;
  }

  Details _decodeWelcomeDetailMap(Map<String, dynamic> detailsMap) {
    return _decodeDetailsMap(detailsMap);
  }

  UnsubscribedDetails _decodeUnsubscribedDetailMap(
    Map<String, dynamic> detailsMap,
  ) {
    return UnsubscribedDetails(
      _coerceNumToInt(detailsMap['subscription']),
      detailsMap['reason'] as String?,
    );
  }

  GoodbyeMessage? _decodeGoodbyeDetailMap(Map<String, dynamic> detailsMap) {
    final message = detailsMap['message'] as String?;
    return message == null ? null : GoodbyeMessage(message);
  }

  void _setLazyCborPayload(
    AbstractMessageWithPayload message,
    Uint8List bytes,
    List<_ByteRange> ranges,
    int argumentsOffset,
  ) {
    final hasArguments = ranges.length > argumentsOffset;
    final hasArgumentsKeywords = ranges.length > argumentsOffset + 1;
    if (!hasArguments && !hasArgumentsKeywords) {
      return;
    }
    if (hasArguments && !hasArgumentsKeywords) {
      final argumentsBytes = _sliceRange(bytes, ranges[argumentsOffset]);
      if (_isDirectCborBinaryFragment(argumentsBytes)) {
        final decodedArguments =
            _definiteCborBinaryView(argumentsBytes) ??
            _decodePayloadFragment(argumentsBytes);
        if (decodedArguments is Uint8List) {
          message.transparentBinaryPayload = decodedArguments;
          return;
        }
      }
    }
    message.setLazyPayload(
      argumentsBytes: hasArguments
          ? _sliceRange(bytes, ranges[argumentsOffset])
          : null,
      argumentsDecoder: hasArguments ? _decodeCborArgumentListFragment : null,
      argumentsKeywordsBytes: hasArgumentsKeywords
          ? _sliceRange(bytes, ranges[argumentsOffset + 1])
          : null,
      argumentsKeywordsDecoder: hasArgumentsKeywords
          ? _decodeCborKeywordMapFragment
          : null,
      encoding: LazyPayloadEncoding.cbor,
    );
  }

  int _decodeCborIntFragment(Uint8List bytes) {
    final decoded = _decodePayloadFragment(bytes);
    if (decoded is int) {
      return decoded;
    }
    throw const FormatException('Expected CBOR integer');
  }

  String _decodeCborStringFragment(Uint8List bytes) {
    final decoded = _decodePayloadFragment(bytes);
    if (decoded is String) {
      return decoded;
    }
    throw ArgumentError('Expected CBOR string but got $decoded');
  }

  Map<String, dynamic> _decodeCborDetailMap(Uint8List bytes) {
    final decoded = _decodePayloadFragment(bytes);
    if (decoded is Map) {
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    }
    throw ArgumentError('Expected CBOR map but got $decoded');
  }

  List<dynamic> _decodeCborArgumentListFragment(Uint8List bytes) {
    _ByteRange? singleItem;
    final header = _readCborArrayHeader(bytes, 0);
    if (header?.length == 1) {
      singleItem = _ByteRange(header!.nextOffset, bytes.length);
    } else if (bytes.isNotEmpty && bytes.first == 0x9f) {
      final next = _skipCborValue(bytes, 1, 0);
      if (next != null && next + 1 == bytes.length && bytes[next] == 0xff) {
        singleItem = _ByteRange(1, next);
      }
    }
    if (singleItem != null) {
      final binary = _definiteCborBinaryView(_sliceRange(bytes, singleItem));
      if (binary != null) {
        return <dynamic>[binary];
      }
    }
    final decoded = _decodePayloadFragment(bytes);
    if (decoded is List) {
      return List<dynamic>.from(decoded);
    }
    throw const FormatException('CBOR arguments must be a list');
  }

  Map<String, dynamic> _decodeCborKeywordMapFragment(Uint8List bytes) {
    final decoded = cbor.decode(bytes);
    if (decoded is! CborMap) {
      throw const FormatException('CBOR keyword arguments must be a map');
    }
    final result = <String, dynamic>{};
    var valid = true;
    decoded.forEach((key, value) {
      final resolvedKey = _cborValueToDart(key);
      if (resolvedKey is! String) {
        valid = false;
        return;
      }
      result[resolvedKey] = _cborValueToDart(value);
    });
    if (!valid) {
      throw const FormatException(
        'CBOR keyword arguments must use string keys',
      );
    }
    return result;
  }

  /// Encode EVENT vectors without joining the complete transport frame.
  List<Uint8List>? serializeEventFragments(Event message) =>
      _serializeCborPayloadSegments(4, [
        MessageTypes.codeEvent,
        message.subscriptionId,
        message.publicationId,
        _serializeEventDetails(message.details),
      ], message);

  @override
  List<Uint8List>? serializeFragments(AbstractMessage message) {
    if (message is Call) {
      return _serializeCborPayloadSegments(4, [
        MessageTypes.codeCall,
        message.requestId,
        _serializeCallOptions(message.options),
        message.procedure,
      ], message);
    }
    if (message is Publish) {
      return _serializeCborPayloadSegments(4, [
        MessageTypes.codePublish,
        message.requestId,
        _serializePublish(message.options),
        message.topic,
      ], message);
    }
    return null;
  }

  @override
  Uint8List serialize(AbstractMessage message) {
    if (message is Hello) {
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codeHello,
            message.realm,
            _serializeDetails(message.details)!,
          ]),
        ),
      );
    }
    if (message is Challenge) {
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codeChallenge,
            message.authMethod,
            _challengeExtraToMap(message.extra),
          ]),
        ),
      );
    }
    if (message is Authenticate) {
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codeAuthenticate,
            message.signature ?? '',
            message.extra ?? {},
          ]),
        ),
      );
    }
    if (message is Welcome) {
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codeWelcome,
            message.sessionId,
            _serializeDetails(message.details)!,
          ]),
        ),
      );
    }
    if (message is Register) {
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codeRegister,
            message.requestId,
            _serializeRegisterOptions(message.options),
            message.procedure,
          ]),
        ),
      );
    }
    if (message is Unregister) {
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codeUnregister,
            message.requestId,
            message.registrationId,
          ]),
        ),
      );
    }
    if (message is Call) {
      return _serializeCborPayloadMessage(4, [
            MessageTypes.codeCall,
            message.requestId,
            _serializeCallOptions(message.options),
            message.procedure,
          ], message) ??
          (() {
            var structuredMessage = [
              MessageTypes.codeCall,
              message.requestId,
              _serializeCallOptions(message.options),
              message.procedure,
            ];
            _appendPayloadToList(structuredMessage, message);
            return Uint8List.fromList(
              cbor.encode(CborValue(structuredMessage)),
            );
          })();
    }
    if (message is Yield) {
      return _serializeCborPayloadMessage(3, [
            MessageTypes.codeYield,
            message.invocationRequestId,
            _serializeYieldOptions(message.options),
          ], message) ??
          (() {
            var structuredMessage = [
              MessageTypes.codeYield,
              message.invocationRequestId,
              _serializeYieldOptions(message.options),
            ];
            _appendPayloadToList(structuredMessage, message);
            return Uint8List.fromList(
              cbor.encode(CborValue(structuredMessage)),
            );
          })();
    }
    if (message is Cancel) {
      final details = <String, Object?>{};
      if (message.options?.mode != null) {
        details['mode'] = message.options!.mode;
      }
      return Uint8List.fromList(
        cbor.encode(
          CborValue([MessageTypes.codeCancel, message.requestId, details]),
        ),
      );
    }
    if (message is Interrupt) {
      final details = <String, Object?>{};
      if (message.options?.mode != null) {
        details['mode'] = message.options!.mode;
      }
      return Uint8List.fromList(
        cbor.encode(
          CborValue([MessageTypes.codeInterrupt, message.requestId, details]),
        ),
      );
    }
    if (message is Invocation) {
      return _serializeCborPayloadMessage(4, [
            MessageTypes.codeInvocation,
            message.requestId,
            message.registrationId,
            _serializeInvocationDetails(message.details),
          ], message) ??
          (() {
            var structuredMessage = [
              MessageTypes.codeInvocation,
              message.requestId,
              message.registrationId,
              _serializeInvocationDetails(message.details),
            ];
            _appendPayloadToList(structuredMessage, message);
            return Uint8List.fromList(
              cbor.encode(CborValue(structuredMessage)),
            );
          })();
    }
    if (message is Publish) {
      return _serializeCborPayloadMessage(4, [
            MessageTypes.codePublish,
            message.requestId,
            _serializePublish(message.options),
            message.topic,
          ], message) ??
          (() {
            var structuredMessage = [
              MessageTypes.codePublish,
              message.requestId,
              _serializePublish(message.options),
              message.topic,
            ];
            _appendPayloadToList(structuredMessage, message);
            return Uint8List.fromList(
              cbor.encode(CborValue(structuredMessage)),
            );
          })();
    }
    if (message is Published) {
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codePublished,
            message.publishRequestId,
            message.publicationId,
          ]),
        ),
      );
    }
    if (message is Event) {
      return _serializeCborPayloadMessage(4, [
            MessageTypes.codeEvent,
            message.subscriptionId,
            message.publicationId,
            _serializeEventDetails(message.details),
          ], message) ??
          (() {
            var structuredMessage = [
              MessageTypes.codeEvent,
              message.subscriptionId,
              message.publicationId,
              _serializeEventDetails(message.details),
            ];
            _appendPayloadToList(structuredMessage, message);
            return Uint8List.fromList(
              cbor.encode(CborValue(structuredMessage)),
            );
          })();
    }
    if (message is Subscribe) {
      var structuredMessage = [
        MessageTypes.codeSubscribe,
        message.requestId,
        _serializeSubscribeOptions(message.options),
        message.topic,
      ];
      return Uint8List.fromList(cbor.encode(CborValue(structuredMessage)));
    }
    if (message is Subscribed) {
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codeSubscribed,
            message.subscribeRequestId,
            message.subscriptionId,
          ]),
        ),
      );
    }
    if (message is Unsubscribe) {
      var structuredMessage = [
        MessageTypes.codeUnsubscribe,
        message.requestId,
        message.subscriptionId,
      ];
      return Uint8List.fromList(cbor.encode(CborValue(structuredMessage)));
    }
    if (message is Unsubscribed) {
      final details = message.details;
      if (details != null) {
        final map = <String, Object?>{};
        if (details.subscription != null) {
          map['subscription'] = details.subscription;
        }
        if (details.reason != null) {
          map['reason'] = details.reason;
        }
        if (map.isNotEmpty) {
          return Uint8List.fromList(
            cbor.encode(
              CborValue([
                MessageTypes.codeUnsubscribed,
                message.unsubscribeRequestId,
                map,
              ]),
            ),
          );
        }
      }
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codeUnsubscribed,
            message.unsubscribeRequestId,
          ]),
        ),
      );
    }
    if (message is Result) {
      final details = <String, Object?>{};
      final resultDetails = message.details;
      if (resultDetails.progress != null) {
        details['progress'] = resultDetails.progress;
      }
      if (resultDetails.pptScheme != null) {
        details['ppt_scheme'] = resultDetails.pptScheme;
      }
      if (resultDetails.pptSerializer != null) {
        details['ppt_serializer'] = resultDetails.pptSerializer;
      }
      if (resultDetails.pptCipher != null) {
        details['ppt_cipher'] = resultDetails.pptCipher;
      }
      if (resultDetails.pptKeyId != null) {
        details['ppt_keyid'] = resultDetails.pptKeyId;
      }
      if (resultDetails.custom.isNotEmpty) {
        details.addAll(resultDetails.custom);
      }
      return _serializeCborPayloadMessage(3, [
            MessageTypes.codeResult,
            message.callRequestId,
            details,
          ], message) ??
          (() {
            final structuredMessage = [
              MessageTypes.codeResult,
              message.callRequestId,
              details,
            ];
            _appendPayloadToList(structuredMessage, message);
            return Uint8List.fromList(
              cbor.encode(CborValue(structuredMessage)),
            );
          })();
    }
    if (message is Error) {
      return _serializeCborPayloadMessage(5, [
            MessageTypes.codeError,
            message.requestTypeId,
            message.requestId,
            message.details,
            message.error,
          ], message) ??
          (() {
            var structuredMessage = [
              MessageTypes.codeError,
              message.requestTypeId,
              message.requestId,
              message.details,
              message.error,
            ];
            _appendPayloadToList(structuredMessage, message);
            return Uint8List.fromList(
              cbor.encode(CborValue(structuredMessage)),
            );
          })();
    }
    if (message is Abort) {
      var structuredMessage = [
        MessageTypes.codeAbort,
        message.message != null ? {'message': message.message!.message} : {},
        message.reason,
      ];
      return Uint8List.fromList(cbor.encode(CborValue(structuredMessage)));
    }
    if (message is Goodbye) {
      var structuredMessage = [
        MessageTypes.codeGoodbye,
        message.message?.message != null
            ? {'message': message.message!.message}
            : {},
        message.reason,
      ];
      return Uint8List.fromList(cbor.encode(CborValue(structuredMessage)));
    }
    if (message is Registered) {
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codeRegistered,
            message.registerRequestId,
            message.registrationId,
          ]),
        ),
      );
    }
    if (message is Unregistered) {
      return Uint8List.fromList(
        cbor.encode(
          CborValue([
            MessageTypes.codeUnregistered,
            message.unregisterRequestId,
          ]),
        ),
      );
    }

    _logger.shout('Could not serialize the message of type: $message');
    throw UnsupportedError(
      'CBOR serializer does not support ${message.runtimeType}',
    );
  }

  Uint8List? _serializeCborPayloadMessage(
    int fixedLength,
    List<Object?> fixedValues,
    AbstractMessageWithPayload message,
  ) {
    final segments = _serializeCborPayloadSegments(
      fixedLength,
      fixedValues,
      message,
    );
    if (segments == null) {
      return null;
    }
    final builder = BytesBuilder(copy: false);
    for (final segment in segments) {
      builder.add(segment);
    }
    return builder.takeBytes();
  }

  List<Uint8List>? _serializeCborPayloadSegments(
    int fixedLength,
    List<Object?> fixedValues,
    AbstractMessageWithPayload message,
  ) {
    final payloadFragments = _lazyCborPayloadFragments(message);
    final arguments =
        payloadFragments == null &&
            !message.hasLazyArguments &&
            !message.hasLazyArgumentsKeywords &&
            message.wireArgumentsKeywords == null
        ? message.wireArguments
        : null;
    // A small argument prefix keeps common binary RPCs segmented, including
    // [topic, payload], without materializing the payload in the CBOR encoder.
    final binaryArgument =
        arguments != null &&
            arguments.isNotEmpty &&
            arguments.length < 24 &&
            arguments.last is Uint8List
        ? arguments.last as Uint8List
        : null;
    if (payloadFragments == null && binaryArgument == null) {
      return null;
    }

    final prefix = BytesBuilder(copy: false)
      ..add([
        _fixArrayHeader(
          fixedLength + (payloadFragments?.length ?? 1),
        ),
      ]);
    for (final value in fixedValues) {
      prefix.add(_encodeCborValue(value));
    }
    if (payloadFragments != null) {
      return <Uint8List>[prefix.takeBytes(), ...payloadFragments];
    }

    prefix.add([_fixArrayHeader(arguments!.length)]);
    for (final argument in arguments.take(arguments.length - 1)) {
      prefix.add(_encodeCborValue(argument));
    }
    prefix.add(_encodeCborByteStringHeader(binaryArgument!.length));
    return <Uint8List>[prefix.takeBytes(), binaryArgument];
  }

  List<Uint8List>? _lazyCborPayloadFragments(
    AbstractMessageWithPayload message,
  ) {
    if (message.lazyPayloadEncoding != LazyPayloadEncoding.cbor) {
      return null;
    }
    final encodedArgs = message.debugEncodedArgumentsBytes;
    final encodedKwargs = message.debugEncodedArgumentsKeywordsBytes;
    if (encodedArgs == null && encodedKwargs == null) {
      return null;
    }

    final fragments = <Uint8List>[];
    if (encodedArgs != null) {
      fragments.add(encodedArgs);
    } else if (encodedKwargs != null) {
      final arguments = message.wireArguments;
      fragments.add(
        arguments == null ? _emptyListBytes : _encodeCborValue(arguments),
      );
    }

    if (encodedKwargs != null) {
      fragments.add(encodedKwargs);
    } else {
      final argumentsKeywords = message.wireArgumentsKeywords;
      if (argumentsKeywords != null) {
        fragments.add(_encodeCborValue(argumentsKeywords));
      }
    }

    return fragments;
  }

  Uint8List _encodeCborValue(Object? value) {
    return Uint8List.fromList(
      cbor.encode(CborValue(_cborEncodablePayloadFragment(value))),
    );
  }

  Uint8List _encodeCborByteStringHeader(int length) {
    if (length < 24) {
      return Uint8List.fromList(<int>[0x40 | length]);
    }
    if (length <= 0xff) {
      return Uint8List.fromList(<int>[0x58, length]);
    }
    if (length <= 0xffff) {
      final bytes = Uint8List(3)..[0] = 0x59;
      ByteData.sublistView(bytes).setUint16(1, length);
      return bytes;
    }
    if (length <= 0xffffffff) {
      final bytes = Uint8List(5)..[0] = 0x5a;
      ByteData.sublistView(bytes).setUint32(1, length);
      return bytes;
    }
    final bytes = Uint8List(9)..[0] = 0x5b;
    ByteData.sublistView(bytes).setUint64(1, length);
    return bytes;
  }

  Object? _cborEncodablePayloadFragment(Object? value) {
    if (value is TransferableTypedData) {
      return value.materialize().asUint8List();
    }
    if (value is Uint8List) {
      return value;
    }
    if (value is List) {
      return value
          .map<Object?>((entry) => _cborEncodablePayloadFragment(entry))
          .toList(growable: false);
    }
    if (value is Map) {
      return value.map<Object?, Object?>(
        (key, entry) => MapEntry(key, _cborEncodablePayloadFragment(entry)),
      );
    }
    return value;
  }

  int _fixArrayHeader(int length) {
    assert(length >= 0 && length <= 23);
    return 0x80 | length;
  }

  dynamic _firstPayload(AbstractMessageWithPayload message) {
    if (message.lazyPayloadEncoding == LazyPayloadEncoding.cbor) {
      final encodedArgs = message.debugEncodedArgumentsBytes;
      final encodedKwargs = message.debugEncodedArgumentsKeywordsBytes;
      if (encodedArgs != null) {
        return _decodePayloadFragment(encodedArgs);
      }
      if (encodedKwargs != null) {
        if (message.wireArguments != null) {
          return message.wireArguments;
        }
        return _decodePayloadFragment(_emptyListBytes);
      }
    }
    return message.transparentBinaryPayload ??
        message.wireArguments ??
        (message.wireArgumentsKeywords != null ? [] : null);
  }

  dynamic _secondPayload(AbstractMessageWithPayload message) {
    if (message.lazyPayloadEncoding == LazyPayloadEncoding.cbor) {
      final encodedKwargs = message.debugEncodedArgumentsKeywordsBytes;
      if (encodedKwargs != null) {
        return _decodePayloadFragment(encodedKwargs);
      }
    }
    if (message.transparentBinaryPayload == null &&
        message.wireArgumentsKeywords != null) {
      return message.wireArgumentsKeywords;
    }
    return null;
  }

  void _appendPayloadToList(
    List structuredMessage,
    AbstractMessageWithPayload message,
  ) {
    final firstPayload = _firstPayload(message);
    if (firstPayload != null) {
      structuredMessage.add(_cborEncodablePayloadFragment(firstPayload));
      final secondPayload = _secondPayload(message);
      if (secondPayload != null) {
        structuredMessage.add(_cborEncodablePayloadFragment(secondPayload));
      }
    }
  }

  Object? _decodePayloadFragment(Uint8List bytes) {
    final decoded = cbor.decode(bytes);
    return _cborValueToDart(decoded);
  }

  Map<String, dynamic> _cborMapToStringMap(CborMap? map) {
    final result = <String, dynamic>{};
    if (map == null) {
      return result;
    }
    map.forEach((key, value) {
      final resolvedKey = _cborValueToDart(key).toString();
      result[resolvedKey] = _cborValueToDart(value);
    });
    return result;
  }

  Map<String, dynamic> _decodeRequiredOptionsMap(
    CborValue rawOptions,
    String messageName,
  ) {
    if (rawOptions is! CborMap) {
      throwInvalidWampOptionsContainer(messageName);
    }
    if (rawOptions.isEmpty) {
      return const <String, dynamic>{};
    }
    final options = <String, dynamic>{};
    rawOptions.forEach((key, value) {
      if (key is! CborString) {
        throwInvalidWampOptionsKey(messageName);
      }
      options[key.toString()] = _cborValueToDart(value);
    });
    return options;
  }

  List<dynamic> _cborListToDart(CborList list) {
    return list.map(_cborValueToDart).toList(growable: false);
  }

  Object? _cborValueToDart(Object? value) {
    if (value is CborBytes) {
      return Uint8List.fromList(value.bytes);
    }
    if (value is CborList) {
      return _cborListToDart(value);
    }
    if (value is CborMap) {
      final result = <Object?, Object?>{};
      value.forEach((key, nestedValue) {
        result[_cborValueToDart(key)] = _cborValueToDart(nestedValue);
      });
      return result;
    }
    if (value is CborValue) {
      return value.toObject();
    }
    return value;
  }

  Map? _serializeDetails(Details details) {
    if (details.roles != null) {
      var roles = {};
      if (details.roles!.caller != null) {
        final callerFeatures = details.roles!.caller!.features;
        if (callerFeatures != null) {
          var callerFeaturesMap = {};
          callerFeaturesMap.addEntries([
            MapEntry('call_canceling', callerFeatures.callCanceling),
            MapEntry('call_timeout', callerFeatures.callTimeout),
            MapEntry(
              'caller_identification',
              callerFeatures.callerIdentification,
            ),
            MapEntry(
              'payload_passthru_mode',
              callerFeatures.payloadPassThruMode,
            ),
            MapEntry(
              'progressive_call_invocations',
              callerFeatures.progressiveCallInvocations,
            ),
            MapEntry(
              'progressive_call_results',
              callerFeatures.progressiveCallResults,
            ),
          ]);
          roles.addEntries([
            MapEntry('caller', {'features': callerFeaturesMap}),
          ]);
        } else {
          roles.addEntries([const MapEntry('caller', {})]);
        }
      }
      if (details.roles!.callee != null) {
        final calleeFeatures = details.roles!.callee!.features;
        if (calleeFeatures != null) {
          var calleeFeaturesMap = {};
          calleeFeaturesMap.addEntries([
            MapEntry(
              'caller_identification',
              calleeFeatures.callerIdentification,
            ),
            MapEntry('call_trustlevels', calleeFeatures.callTrustlevels),
            MapEntry(
              'pattern_based_registration',
              calleeFeatures.patternBasedRegistration,
            ),
            MapEntry('shared_registration', calleeFeatures.sharedRegistration),
            MapEntry('call_timeout', calleeFeatures.callTimeout),
            MapEntry('call_canceling', calleeFeatures.callCanceling),
            MapEntry(
              'progressive_call_invocations',
              calleeFeatures.progressiveCallInvocations,
            ),
            MapEntry(
              'progressive_call_results',
              calleeFeatures.progressiveCallResults,
            ),
            MapEntry(
              'payload_passthru_mode',
              calleeFeatures.payloadPassThruMode,
            ),
          ]);
          roles.addEntries([
            MapEntry('callee', {'features': calleeFeaturesMap}),
          ]);
        } else {
          roles.addEntries([const MapEntry('callee', {})]);
        }
      }
      if (details.roles!.subscriber != null) {
        final subscriberFeatures = details.roles!.subscriber!.features;
        if (subscriberFeatures != null) {
          var subscriberFeaturesMap = {};
          subscriberFeaturesMap.addEntries([
            MapEntry(
              'publisher_identification',
              subscriberFeatures.publisherIdentification,
            ),
            MapEntry(
              'publication_trustlevels',
              subscriberFeatures.publicationTrustLevels,
            ),
            MapEntry(
              'pattern_based_subscription',
              subscriberFeatures.patternBasedSubscription,
            ),
            MapEntry(
              'payload_passthru_mode',
              subscriberFeatures.payloadPassThruMode,
            ),
            MapEntry(
              'subscription_revocation',
              subscriberFeatures.subscriptionRevocation,
            ),
          ]);
          roles.addEntries([
            MapEntry('subscriber', {'features': subscriberFeaturesMap}),
          ]);
        } else {
          roles.addEntries([const MapEntry('subscriber', {})]);
        }
      }
      if (details.roles!.publisher != null) {
        final publisherFeatures = details.roles!.publisher!.features;
        if (publisherFeatures != null) {
          var publisherFeaturesMap = {};
          publisherFeaturesMap.addEntries([
            MapEntry(
              'publisher_identification',
              publisherFeatures.publisherIdentification,
            ),
            MapEntry(
              'subscriber_blackwhite_listing',
              publisherFeatures.subscriberBlackWhiteListing,
            ),
            MapEntry(
              'publisher_exclusion',
              publisherFeatures.publisherExclusion,
            ),
            MapEntry(
              'payload_passthru_mode',
              publisherFeatures.payloadPassThruMode,
            ),
          ]);
          roles.addEntries([
            MapEntry('publisher', {'features': publisherFeaturesMap}),
          ]);
        } else {
          roles.addEntries([const MapEntry('publisher', {})]);
        }
      }
      if (details.roles!.broker != null) {
        final brokerFeatures = details.roles!.broker!.features;
        final brokerMap = <String, dynamic>{};
        if (brokerFeatures != null) {
          brokerMap['features'] = {
            'publisher_identification': brokerFeatures.publisherIdentification,
            'publication_trustlevels': brokerFeatures.publicationTrustLevels,
            'pattern_based_subscription':
                brokerFeatures.patternBasedSubscription,
            'subscription_meta_api': brokerFeatures.subscriptionMetaApi,
            'subscriber_blackwhite_listing':
                brokerFeatures.subscriberBlackWhiteListing,
            'session_meta_api': brokerFeatures.sessionMetaApi,
            'publisher_exclusion': brokerFeatures.publisherExclusion,
            'event_history': brokerFeatures.eventHistory,
            'payload_passthru_mode': brokerFeatures.payloadPassThruMode,
          };
        }
        if (details.roles!.broker!.reflection != null) {
          brokerMap['reflection'] = details.roles!.broker!.reflection;
        }
        roles.addEntries([MapEntry('broker', brokerMap)]);
      }
      if (details.roles!.dealer != null) {
        final dealerFeatures = details.roles!.dealer!.features;
        final dealerMap = <String, dynamic>{};
        if (dealerFeatures != null) {
          dealerMap['features'] = {
            'caller_identification': dealerFeatures.callerIdentification,
            'call_trustlevels': dealerFeatures.callTrustLevels,
            'pattern_based_registration':
                dealerFeatures.patternBasedRegistration,
            'registration_meta_api': dealerFeatures.registrationMetaApi,
            'shared_registration': dealerFeatures.sharedRegistration,
            'session_meta_api': dealerFeatures.sessionMetaApi,
            'call_timeout': dealerFeatures.callTimeout,
            'call_canceling': dealerFeatures.callCanceling,
            'progressive_call_invocations':
                dealerFeatures.progressiveCallInvocations,
            'progressive_call_results': dealerFeatures.progressiveCallResults,
            'payload_passthru_mode': dealerFeatures.payloadPassThruMode,
          };
        }
        if (details.roles!.dealer!.reflection != null) {
          dealerMap['reflection'] = details.roles!.dealer!.reflection;
        }
        roles.addEntries([MapEntry('dealer', dealerMap)]);
      }
      var detailsParts = <String, dynamic>{};
      detailsParts['roles'] = roles;
      if (details.realm != null) {
        detailsParts['realm'] = details.realm;
      }
      if (details.authid != null) {
        detailsParts['authid'] = details.authid;
      }
      if (details.authmethod != null) {
        detailsParts['authmethod'] = details.authmethod;
      }
      if (details.authprovider != null) {
        detailsParts['authprovider'] = details.authprovider;
      }
      if (details.authrole != null) {
        detailsParts['authrole'] = details.authrole;
      }
      if (details.authmethods != null && details.authmethods!.isNotEmpty) {
        detailsParts['authmethods'] = details.authmethods;
      }
      if (details.authextra != null) {
        detailsParts['authextra'] = details.authextra;
      }
      if (details.custom.isNotEmpty) {
        details.custom.forEach((key, value) {
          detailsParts.putIfAbsent(key, () => value);
        });
      }
      return detailsParts;
    } else {
      return null;
    }
  }

  Map _serializeRegisterOptions(RegisterOptions? options) {
    var optionMap = {};
    if (options != null) {
      if (options.match != null) {
        optionMap.addEntries([MapEntry('match', options.match)]);
      }
      if (options.discloseCaller != null) {
        optionMap.addEntries([
          MapEntry('disclose_caller', options.discloseCaller),
        ]);
      }
      if (options.invoke != null) {
        optionMap.addEntries([MapEntry('invoke', options.invoke)]);
      }
      if (options.forwardTimeout != null) {
        optionMap.addEntries([
          MapEntry('forward_timeout', options.forwardTimeout),
        ]);
      }
      if (options.custom.isNotEmpty) {
        optionMap.addAll(options.custom);
      }
    }

    return optionMap;
  }

  Map _serializeCallOptions(CallOptions? options) {
    var optionMap = {};
    if (options != null) {
      if (options.progress != null) {
        optionMap.addEntries([MapEntry('progress', options.progress!)]);
      }
      if (options.receiveProgress != null) {
        optionMap.addEntries([
          MapEntry('receive_progress', options.receiveProgress!),
        ]);
      }
      if (options.discloseMe != null) {
        optionMap.addEntries([MapEntry('disclose_me', options.discloseMe!)]);
      }
      if (options.timeout != null) {
        optionMap.addEntries([MapEntry('timeout', options.timeout!)]);
      }
      if (options.pptScheme != null) {
        optionMap.addEntries([MapEntry('ppt_scheme', options.pptScheme!)]);
      }
      if (options.pptSerializer != null) {
        optionMap.addEntries([
          MapEntry('ppt_serializer', options.pptSerializer!),
        ]);
      }
      if (options.pptCipher != null) {
        optionMap.addEntries([MapEntry('ppt_cipher', options.pptCipher!)]);
      }
      if (options.pptKeyId != null) {
        optionMap.addEntries([MapEntry('ppt_keyid', options.pptKeyId!)]);
      }
      if (options.custom.isNotEmpty) {
        optionMap.addAll(options.custom);
      }
    }
    return optionMap;
  }

  Map _serializeYieldOptions(YieldOptions? options) {
    var optionsMap = {};
    if (options != null) {
      optionsMap.addEntries([MapEntry('progress', options.progress)]);
      if (options.pptScheme != null) {
        optionsMap.addEntries([MapEntry('ppt_scheme', options.pptScheme!)]);
      }
      if (options.pptSerializer != null) {
        optionsMap.addEntries([
          MapEntry('ppt_serializer', options.pptSerializer!),
        ]);
      }
      if (options.pptCipher != null) {
        optionsMap.addEntries([MapEntry('ppt_cipher', options.pptCipher!)]);
      }
      if (options.pptKeyId != null) {
        optionsMap.addEntries([MapEntry('ppt_keyid', options.pptKeyId!)]);
      }
      if (options.custom.isNotEmpty) {
        optionsMap.addAll(options.custom);
      }
    }
    return optionsMap;
  }

  Map _serializePublish(PublishOptions? options) {
    var optionMap = {};
    if (options != null) {
      if (options.retain != null) {
        optionMap.addEntries([MapEntry('retain', options.retain)]);
      }
      if (options.discloseMe != null) {
        optionMap.addEntries([MapEntry('disclose_me', options.discloseMe)]);
      }
      if (options.acknowledge != null) {
        optionMap.addEntries([MapEntry('acknowledge', options.acknowledge)]);
      }
      if (options.excludeMe != null) {
        optionMap.addEntries([MapEntry('exclude_me', options.excludeMe)]);
      }
      if (options.exclude != null) {
        optionMap.addEntries([MapEntry('exclude', options.exclude)]);
      }
      if (options.excludeAuthId != null) {
        optionMap.addEntries([
          MapEntry('exclude_authid', options.excludeAuthId),
        ]);
      }
      if (options.excludeAuthRole != null) {
        optionMap.addEntries([
          MapEntry('exclude_authrole', options.excludeAuthRole),
        ]);
      }
      if (options.eligible != null) {
        optionMap.addEntries([MapEntry('eligible', options.eligible)]);
      }
      if (options.eligibleAuthId != null) {
        optionMap.addEntries([
          MapEntry('eligible_authid', options.eligibleAuthId),
        ]);
      }
      if (options.eligibleAuthRole != null) {
        optionMap.addEntries([
          MapEntry('eligible_authrole', options.eligibleAuthRole),
        ]);
      }
      if (options.pptScheme != null) {
        optionMap.addEntries([MapEntry('ppt_scheme', options.pptScheme)]);
      }
      if (options.pptSerializer != null) {
        optionMap.addEntries([
          MapEntry('ppt_serializer', options.pptSerializer),
        ]);
      }
      if (options.pptCipher != null) {
        optionMap.addEntries([MapEntry('ppt_cipher', options.pptCipher)]);
      }
      if (options.pptKeyId != null) {
        optionMap.addEntries([MapEntry('ppt_keyid', options.pptKeyId)]);
      }
      if (options.custom.isNotEmpty) {
        optionMap.addAll(options.custom);
      }
    }
    return optionMap;
  }

  Map<String, dynamic> _serializeEventDetails(EventDetails details) {
    final map = <String, dynamic>{};
    if (details.publisher != null) {
      map['publisher'] = details.publisher;
    }
    if (details.topic != null) {
      map['topic'] = details.topic;
    }
    if (details.trustlevel != null) {
      map['trustlevel'] = details.trustlevel;
    }
    if (details.pptScheme != null) {
      map['ppt_scheme'] = details.pptScheme;
    }
    if (details.pptSerializer != null) {
      map['ppt_serializer'] = details.pptSerializer;
    }
    if (details.pptCipher != null) {
      map['ppt_cipher'] = details.pptCipher;
    }
    if (details.pptKeyId != null) {
      map['ppt_keyid'] = details.pptKeyId;
    }
    if (details.custom.isNotEmpty) {
      map.addAll(details.custom);
    }
    return map;
  }

  Map<String, dynamic> _serializeInvocationDetails(InvocationDetails details) {
    final map = <String, dynamic>{};
    if (details.caller != null) {
      map['caller'] = details.caller;
    }
    if (details.procedure != null) {
      map['procedure'] = details.procedure;
    }
    if (details.progress != null) {
      map['progress'] = details.progress;
    }
    if (details.receiveProgress != null) {
      map['receive_progress'] = details.receiveProgress;
    }
    if (details.timeout != null) {
      map['timeout'] = details.timeout;
    }
    if (details.pptScheme != null) {
      map['ppt_scheme'] = details.pptScheme;
    }
    if (details.pptSerializer != null) {
      map['ppt_serializer'] = details.pptSerializer;
    }
    if (details.pptCipher != null) {
      map['ppt_cipher'] = details.pptCipher;
    }
    if (details.pptKeyId != null) {
      map['ppt_keyid'] = details.pptKeyId;
    }
    if (details.custom.isNotEmpty) {
      map.addAll(details.custom);
    }
    return map;
  }

  Map _serializeSubscribeOptions(SubscribeOptions? options) {
    var jsonOptions = {};
    if (options != null) {
      if (options.getRetained != null) {
        jsonOptions.addEntries([MapEntry('get_retained', options.getRetained)]);
      }
      if (options.match != null) {
        jsonOptions.addEntries([MapEntry('match', options.match)]);
      }
      if (options.metaTopic != null) {
        jsonOptions.addEntries([MapEntry('meta_topic', options.metaTopic)]);
      }
      if (options.custom.isNotEmpty) {
        jsonOptions.addAll(options.custom);
      }
      options
          .getCustomValues<dynamic>(SubscribeOptions.customSerializerCbor)
          .forEach((key, value) {
            jsonOptions.addEntries([MapEntry(key, value)]);
          });
    }

    return jsonOptions;
  }

  Map<String, dynamic> _extractCustomCborDetails(
    Map<String, dynamic> source,
    Set<String> knownKeys,
  ) {
    Map<String, dynamic>? custom;
    source.forEach((key, value) {
      if (knownKeys.contains(key)) {
        return;
      }
      custom ??= <String, dynamic>{};
      custom![key] = value;
    });
    return custom ?? <String, dynamic>{};
  }

  /// Converts a uint8 data into a PPT Payload Object
  @override
  PPTPayload? deserializePPT(Uint8List binPayload) {
    final binaryPayload = _deserializeSingleBinaryPpt(binPayload);
    if (binaryPayload != null) {
      return binaryPayload;
    }
    _validateCompleteCborValue(binPayload);
    List<dynamic>? arguments;
    Map<String, dynamic>? argumentsKeywords;

    final decodedMessage = cbor.decode(binPayload);
    if (decodedMessage is CborMap) {
      // Lookup compares encoded keys, so ignored text keys still need validation.
      try {
        for (final key in decodedMessage.keys) {
          if (key is CborString) key.toString();
        }
      } on FormatException {
        throw const FormatException('Invalid CBOR PPT map key');
      }
      if (decodedMessage[CborString('args')] != null &&
          decodedMessage[CborString('args')] is CborList) {
        arguments = _cborListToDart(
          decodedMessage[CborString('args')] as CborList,
        );
      }

      if (decodedMessage[CborString('kwargs')] != null &&
          decodedMessage[CborString('kwargs')] is CborMap) {
        final keywords =
            _cborValueToDart(decodedMessage[CborString('kwargs')])!
                as Map<Object?, Object?>;
        if (keywords.keys.any((key) => key is! String)) {
          throw const FormatException(
            'CBOR PPT keyword arguments must use string keys',
          );
        }
        argumentsKeywords = Map.castFrom<Object?, Object?, String, dynamic>(
          keywords,
        );
      }

      return PPTPayload(
        arguments: arguments,
        argumentsKeywords: argumentsKeywords,
      );
    }
    return null;
  }

  /// Converts a PPT Payload Object into a uint8 array
  @override
  Uint8List serializePPT(PPTPayload pptPayload) {
    return serializePPTFragments(
      arguments: pptPayload.arguments,
      argumentsKeywords: pptPayload.argumentsKeywords,
    );
  }

  @override
  Uint8List serializePPTFragments({
    Uint8List? argumentsBytes,
    Uint8List? argumentsKeywordsBytes,
    List<dynamic>? arguments,
    Map<String, dynamic>? argumentsKeywords,
  }) {
    final binaryArgument =
        argumentsBytes == null &&
            argumentsKeywordsBytes == null &&
            argumentsKeywords == null &&
            arguments?.length == 1 &&
            arguments!.single is Uint8List
        ? arguments.single as Uint8List
        : null;
    if (binaryArgument != null) {
      return (BytesBuilder(copy: false)
            ..add(const [0xa2])
            ..add(_pptArgsKeyBytes)
            ..add(const [0x81])
            ..add(_encodeCborByteStringHeader(binaryArgument.length))
            ..add(binaryArgument)
            ..add(_pptKwargsKeyBytes)
            ..add(_nullBytes))
          .takeBytes();
    }
    final argsBytes = argumentsBytes ?? _encodeCborValue(arguments);
    final kwargsBytes =
        argumentsKeywordsBytes ?? _encodeCborValue(argumentsKeywords);
    final builder = BytesBuilder(copy: false)
      ..add([0xa2])
      ..add(_pptArgsKeyBytes)
      ..add(argsBytes.isEmpty ? _nullBytes : argsBytes)
      ..add(_pptKwargsKeyBytes)
      ..add(kwargsBytes.isEmpty ? _nullBytes : kwargsBytes);
    return builder.takeBytes();
  }

  PPTPayload? _deserializeSingleBinaryPpt(Uint8List bytes) {
    var offset = 0;
    if (bytes.isEmpty || bytes[offset++] != 0xa2) {
      return null;
    }
    if (!_matchesAt(bytes, offset, _pptArgsKeyBytes)) {
      return null;
    }
    offset += _pptArgsKeyBytes.length;
    if (offset >= bytes.length || bytes[offset++] != 0x81) {
      return null;
    }
    if (offset >= bytes.length || bytes[offset] >> 5 != 2) {
      return null;
    }
    final lead = bytes[offset++];
    final lengthInfo = _readCborLength(bytes, offset, lead & 0x1f);
    final length = lengthInfo?.length;
    if (length == null) {
      return null;
    }
    final start = lengthInfo!.nextOffset;
    final end = start + length;
    if (end > bytes.length || !_matchesAt(bytes, end, _pptKwargsKeyBytes)) {
      return null;
    }
    offset = end + _pptKwargsKeyBytes.length;
    if (offset + 1 != bytes.length || bytes[offset] != 0xf6) {
      return null;
    }
    return PPTPayload(
      arguments: <dynamic>[Uint8List.sublistView(bytes, start, end)],
    );
  }

  bool _matchesAt(Uint8List bytes, int offset, Uint8List expected) {
    if (offset + expected.length > bytes.length) {
      return false;
    }
    for (var index = 0; index < expected.length; index++) {
      if (bytes[offset + index] != expected[index]) {
        return false;
      }
    }
    return true;
  }

  Map<String, Object?> _challengeExtraToMap(Extra extra) {
    return extra.toMap();
  }
}

class _ByteRange {
  const _ByteRange(this.start, this.end);

  final int start;
  final int end;
}

class _CborArrayHeader {
  const _CborArrayHeader(this.length, this.nextOffset);

  final int length;
  final int nextOffset;
}

Uint8List _sliceRange(Uint8List bytes, _ByteRange range) {
  return Uint8List.sublistView(bytes, range.start, range.end);
}

bool _isDirectCborBinaryFragment(Uint8List bytes) {
  return bytes.isNotEmpty && bytes.first >> 5 == 2;
}

/// Decodes flat arguments containing definite byte strings without making the
/// CBOR decoder copy each large byte string through intermediate buffers.
///
/// [copyBinary] must return independently owned, writable storage. It is called
/// only after the whole flat array has been validated. Unsupported shapes return
/// null so callers can decode the original document, preserving tags and shared
/// references. No borrowed binary view escapes through the returned arguments.
List<dynamic>? tryDecodeFlatBinaryArguments(
  Uint8List bytes, {
  required Uint8List Function(Uint8List bytes) copyBinary,
}) {
  final indefinite = bytes.isNotEmpty && bytes.first == 0x9f;
  final header = _readCborArrayHeader(bytes, 0);
  if (!indefinite && header == null) return null;
  var offset = indefinite ? 1 : header!.nextOffset;
  final arguments = <dynamic>[];
  final binaryIndices = <int>[];
  while (indefinite || arguments.length < header!.length) {
    if (offset >= bytes.length) return null;
    if (indefinite && bytes[offset] == 0xff) {
      offset++;
      break;
    }
    final lead = bytes[offset];
    final major = lead >> 5;
    // Keep containers, tags, indefinite strings and reserved values together in
    // the original decoder. Scalar fragments cannot carry shared references.
    if (major == 4 || major == 5 || major == 6 || (lead & 0x1f) >= 28) {
      return null;
    }
    // Integer values and floating-point bit patterns may exceed the safe length
    // range used by the container skipper. Their encoded width is fixed.
    final next = major == 0 || major == 1 || major == 7
        ? offset +
              1 +
              switch (lead & 0x1f) {
                24 => 1,
                25 => 2,
                26 => 4,
                27 => 8,
                _ => 0,
              }
        : _skipCborValue(bytes, offset, 0);
    if (next == null || next <= offset || next > bytes.length) return null;
    final fragment = Uint8List.sublistView(bytes, offset, next);
    if (major == 2) {
      final binary = _definiteCborBinaryView(fragment);
      if (binary == null) return null;
      binaryIndices.add(arguments.length);
      arguments.add(binary);
    } else {
      arguments.add(cbor.decode(fragment).toObject());
    }
    offset = next;
  }
  if (offset != bytes.length || binaryIndices.isEmpty) return null;
  for (final index in binaryIndices) {
    final source = arguments[index] as Uint8List;
    final owned = copyBinary(source);
    if (owned.length != source.length) {
      throw ArgumentError('Owned CBOR byte copy has the wrong length');
    }
    arguments[index] = owned;
  }
  return arguments;
}

Uint8List? _definiteCborBinaryView(Uint8List bytes) {
  if (!_isDirectCborBinaryFragment(bytes)) {
    return null;
  }
  final lengthInfo = _readCborLength(bytes, 1, bytes.first & 0x1f);
  final length = lengthInfo?.length;
  if (lengthInfo == null || length == null) {
    return null;
  }
  final end = lengthInfo.nextOffset + length;
  if (end != bytes.length) {
    return null;
  }
  return Uint8List.sublistView(bytes, lengthInfo.nextOffset, end);
}

List<_ByteRange>? _parseCborTopLevelRanges(Uint8List bytes) {
  if (bytes.isNotEmpty && bytes[0] == 0x9f) {
    var offset = 1;
    final ranges = <_ByteRange>[];
    while (true) {
      if (offset >= bytes.length) {
        return null;
      }
      if (bytes[offset] == 0xff) {
        offset++;
        break;
      }
      if (ranges.length == serializerMaxWampMessageFields) {
        validateWampMessageFieldCount(ranges.length + 1);
      }
      final start = offset;
      final next = _skipCborValue(bytes, offset, 0);
      if (next == null) {
        return null;
      }
      ranges.add(_ByteRange(start, next));
      offset = next;
    }
    if (offset != bytes.length) {
      throw const FormatException('Trailing data after CBOR WAMP message');
    }
    return ranges;
  }

  final header = _readCborArrayHeader(bytes, 0);
  if (header == null) {
    return null;
  }
  validateWampMessageFieldCount(header.length);
  var offset = header.nextOffset;
  final ranges = <_ByteRange>[];
  for (var index = 0; index < header.length; index++) {
    final start = offset;
    final next = _skipCborValue(bytes, offset, 0);
    if (next == null) {
      return null;
    }
    ranges.add(_ByteRange(start, next));
    offset = next;
  }
  if (offset != bytes.length) {
    throw const FormatException('Trailing data after CBOR WAMP message');
  }
  return ranges;
}

_CborArrayHeader? _readCborArrayHeader(Uint8List bytes, int offset) {
  if (offset >= bytes.length) {
    return null;
  }
  final lead = bytes[offset];
  final majorType = lead >> 5;
  if (majorType != 4) {
    return null;
  }
  final lengthInfo = _readCborLength(bytes, offset + 1, lead & 0x1f);
  if (lengthInfo == null || lengthInfo.length == null) {
    return null;
  }
  return _CborArrayHeader(lengthInfo.length!, lengthInfo.nextOffset);
}

class _CborLengthInfo {
  const _CborLengthInfo(this.length, this.nextOffset);

  final int? length;
  final int nextOffset;
}

_CborLengthInfo? _readCborLength(
  Uint8List bytes,
  int offset,
  int additionalInfo,
) {
  if (additionalInfo < 24) {
    return _CborLengthInfo(additionalInfo, offset);
  }
  switch (additionalInfo) {
    case 24:
      if (offset + 1 > bytes.length) {
        return null;
      }
      return _CborLengthInfo(bytes[offset], offset + 1);
    case 25:
      if (offset + 2 > bytes.length) {
        return null;
      }
      return _CborLengthInfo(
        ByteData.sublistView(bytes, offset, offset + 2).getUint16(0),
        offset + 2,
      );
    case 26:
      if (offset + 4 > bytes.length) {
        return null;
      }
      return _CborLengthInfo(
        ByteData.sublistView(bytes, offset, offset + 4).getUint32(0),
        offset + 4,
      );
    case 27:
      if (offset + 8 > bytes.length) {
        return null;
      }
      final data = ByteData.sublistView(bytes, offset, offset + 8);
      final high = data.getUint32(0);
      final low = data.getUint32(4);
      final value = (BigInt.from(high) << 32) | BigInt.from(low);
      if (value > BigInt.from(0x7fffffff)) {
        return null;
      }
      return _CborLengthInfo(value.toInt(), offset + 8);
    case 31:
      return _CborLengthInfo(null, offset);
    default:
      return null;
  }
}

int? _skipCborValue(Uint8List bytes, int offset, int parentDepth) {
  if (offset >= bytes.length) {
    return null;
  }
  final lead = bytes[offset];
  final majorType = lead >> 5;
  final additionalInfo = lead & 0x1f;
  final lengthInfo = _readCborLength(bytes, offset + 1, additionalInfo);
  if (lengthInfo == null) {
    return null;
  }
  switch (majorType) {
    case 0:
    case 1:
      return lengthInfo.nextOffset;
    case 2:
    case 3:
      if (lengthInfo.length == null) {
        return _skipIndefiniteCborStringsOrBytes(
          bytes,
          lengthInfo.nextOffset,
          parentDepth,
        );
      }
      final next = lengthInfo.nextOffset + lengthInfo.length!;
      return next <= bytes.length ? next : null;
    case 4:
      return lengthInfo.length == null
          ? _skipIndefiniteCborArray(
              bytes,
              lengthInfo.nextOffset,
              parentDepth,
            )
          : _skipDefiniteCborArray(
              bytes,
              lengthInfo.nextOffset,
              lengthInfo.length!,
              parentDepth,
            );
    case 5:
      return lengthInfo.length == null
          ? _skipIndefiniteCborMap(
              bytes,
              lengthInfo.nextOffset,
              parentDepth,
            )
          : _skipDefiniteCborMap(
              bytes,
              lengthInfo.nextOffset,
              lengthInfo.length!,
              parentDepth,
            );
    case 6:
      return _skipCborValue(
        bytes,
        lengthInfo.nextOffset,
        enterSerializerContainer(parentDepth),
      );
    case 7:
      return lengthInfo.nextOffset;
    default:
      return null;
  }
}

void _validateCompleteCborValue(Uint8List bytes) {
  final end = _skipCborValue(bytes, 0, -1);
  if (end != bytes.length) {
    throw const FormatException('Invalid CBOR payload');
  }
}

@pragma('vm:never-inline')
Never _throwCborCollectionLength() {
  throw const FormatException(
    'CBOR collection length exceeds available bytes',
  );
}

int? _skipDefiniteCborArray(
  Uint8List bytes,
  int offset,
  int length,
  int parentDepth,
) {
  if (length == 0) {
    return offset;
  }
  if (length > bytes.length - offset) {
    _throwCborCollectionLength();
  }
  final depth = enterSerializerContainer(parentDepth);
  var current = offset;
  for (var index = 0; index < length; index++) {
    final next = _skipCborValue(bytes, current, depth);
    if (next == null) {
      return null;
    }
    current = next;
  }
  return current;
}

int? _skipDefiniteCborMap(
  Uint8List bytes,
  int offset,
  int length,
  int parentDepth,
) {
  if (length == 0) {
    return offset;
  }
  if (length > (bytes.length - offset) ~/ 2) {
    _throwCborCollectionLength();
  }
  final depth = enterSerializerContainer(parentDepth);
  var current = offset;
  for (var index = 0; index < length; index++) {
    final nextKey = _skipCborValue(bytes, current, depth);
    if (nextKey == null) {
      return null;
    }
    final nextValue = _skipCborValue(bytes, nextKey, depth);
    if (nextValue == null) {
      return null;
    }
    current = nextValue;
  }
  return current;
}

int? _skipIndefiniteCborStringsOrBytes(
  Uint8List bytes,
  int offset,
  int parentDepth,
) {
  final depth = enterSerializerContainer(parentDepth);
  var current = offset;
  while (true) {
    if (current >= bytes.length) {
      return null;
    }
    if (bytes[current] == 0xff) {
      return current + 1;
    }
    final next = _skipCborValue(bytes, current, depth);
    if (next == null) {
      return null;
    }
    current = next;
  }
}

int? _skipIndefiniteCborArray(
  Uint8List bytes,
  int offset,
  int parentDepth,
) {
  final depth = enterSerializerContainer(parentDepth);
  var current = offset;
  while (true) {
    if (current >= bytes.length) {
      return null;
    }
    if (bytes[current] == 0xff) {
      return current + 1;
    }
    final next = _skipCborValue(bytes, current, depth);
    if (next == null) {
      return null;
    }
    current = next;
  }
}

int? _skipIndefiniteCborMap(
  Uint8List bytes,
  int offset,
  int parentDepth,
) {
  final depth = enterSerializerContainer(parentDepth);
  var current = offset;
  while (true) {
    if (current >= bytes.length) {
      return null;
    }
    if (bytes[current] == 0xff) {
      return current + 1;
    }
    final nextKey = _skipCborValue(bytes, current, depth);
    if (nextKey == null) {
      return null;
    }
    final nextValue = _skipCborValue(bytes, nextKey, depth);
    if (nextValue == null) {
      return null;
    }
    current = nextValue;
  }
}

int? _coerceNumToInt(Object? value) {
  if (value is int) {
    return value;
  }
  return null;
}
