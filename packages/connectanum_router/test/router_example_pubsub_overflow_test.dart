@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:connectanum_core/connectanum_core.dart' as core;
import 'package:connectanum_mcp/connectanum_mcp_io.dart';
import 'package:connectanum_router/connectanum_router.dart' show RouterSession;
import 'package:test/test.dart';

import '../example/router_hosted_mcp.dart' as example;

const _topic = 'example.events.task';
const _resource = 'app://example/context/live';

final class _AcceptedBeforeDelivered implements RouterSession {
  void Function(McpWampEvent)? receive;
  final List<String> accepted = [];
  McpWampEvent? pending;

  @override
  Future<core.Published?> publish(
    String topic, {
    List<dynamic>? arguments,
    Map<String, dynamic>? argumentsKeywords,
    core.PublishOptions? options,
  }) async {
    expect(topic, _topic);
    expect(options?.acknowledge, isTrue);
    accepted.add(argumentsKeywords!['taskId'] as String);
    final event = McpWampEvent(
      subscriptionId: 17,
      publicationId: accepted.length,
      topic: topic,
      argumentsKeywords: argumentsKeywords,
    );
    if (accepted.length == 3) {
      pending = event;
    } else {
      receive!(event);
    }
    return core.Published(accepted.length, accepted.length);
  }

  void deliverPending() {
    final event = pending;
    expect(event, isNotNull, reason: 'Fence follows the third publish ACK');
    pending = null;
    receive!(event!);
  }

  void disconnect() {
    receive = null;
    pending = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError(
    'Unexpected publisher operation: ${invocation.memberName}',
  );
}

void main() {
  for (final directJson in [false, true]) {
    for (final deliverThird in [true, false]) {
      test(
        'overflow publication delivery direct=$directJson delivery=$deliverThird',
        () async {
          final publisher = _AcceptedBeforeDelivered();
          var fences = 0;
          var unsubscribed = 0;
          addTearDown(publisher.disconnect);
          final api = McpWampApi(
            name: 'controlled-overflow',
            procedures: const [],
            topics: [
              McpWampTopic(topic: _topic, allowPublish: false),
            ],
          );
          final protocol = McpServer(
            serverInfo: const McpServerInfo(name: 'overflow', version: '1.0.0'),
            tools: api.toTools(
              maxBufferedEventBytes: 4096,
              subscribe: (request, onEvent) async {
                expect(request.queueLimit, 1);
                publisher.receive = onEvent;
                return const McpWampSubscription(
                  topic: _topic,
                  subscriptionId: 17,
                );
              },
              unsubscribe: (_) async {
                unsubscribed++;
                publisher.disconnect();
              },
            ),
            resources: [
              McpResource(
                uri: _resource,
                name: 'delivery-fence',
                read: (_) {
                  fences++;
                  if (deliverThird) publisher.deliverPending();
                  return const [
                    McpTextResourceContent(
                      uri: _resource,
                      mimeType: 'application/json',
                      text: '{}',
                    ),
                  ];
                },
              ),
            ],
          );
          final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
          addTearDown(() => server.close(force: true));
          var cursor = 0;
          final batches = <Object?>[];
          final deliverySessions = <String?>[];
          final deliveryStreams = <bool>[];
          server.listen((request) async {
            final body = Map<String, Object?>.from(
              jsonDecode(await utf8.decoder.bind(request).join()) as Map,
            );
            // The router's direct JSON alias delegates to the same MCP tool.
            if (body['method'] == 'connectanum.tool.call') {
              body['method'] = 'tools/call';
            }
            if (body['method'] == 'resources/read') {
              expect((body['params'] as Map)['uri'], _resource);
              deliverySessions.add(request.headers.value('mcp-session-id'));
              deliveryStreams.add(
                request.headers
                        .value(HttpHeaders.acceptHeader)
                        ?.contains('text/event-stream') ??
                    false,
              );
            }
            final result = await protocol.handleMessage(body);
            if (result is Map && result['result'] is Map) {
              final content = (result['result'] as Map)['structuredContent'];
              if (content is Map && content['events'] is List) {
                batches.add(content);
              }
            }
            if (result == null) {
              request.response.statusCode = HttpStatus.accepted;
            } else if (request.headers
                    .value(HttpHeaders.acceptHeader)
                    ?.contains('text/event-stream') ??
                false) {
              request.response.headers.contentType = ContentType(
                'text',
                'event-stream',
                charset: 'utf-8',
              );
              request.response.headers.set(
                'mcp-session-id',
                'overflow-session',
              );
              request.response.write(
                'id: overflow-${++cursor}\nevent: message\ndata: ${jsonEncode(result)}\n\n',
              );
            } else {
              request.response.headers.contentType = ContentType.json;
              request.response.write(jsonEncode(result));
            }
            await request.response.close();
          });
          final client = McpStreamableHttpClient(
            Uri.parse('http://127.0.0.1:${server.port}/mcp'),
          );
          addTearDown(client.close);
          await client.initialize(
            protocolVersion:
                McpStreamableHttpClient.latestSessionProtocolVersion,
          );
          await client.notifyInitialized();
          final future = example.smokeMcpPubSubQueueOverflow(
            client,
            publisher,
            label: 'controlled',
            directJson: directJson,
          );
          if (deliverThird) {
            try {
              await future;
            } on StateError catch (error, stack) {
              Error.throwWithStackTrace(
                StateError(
                  '${error.message} Observed real queue: ${jsonEncode(batches)}',
                ),
                stack,
              );
            }
          } else {
            await expectLater(
              future,
              throwsA(
                isA<StateError>().having(
                  (error) => error.message,
                  'message',
                  contains(
                    'queue overflow did not retain only the newest event',
                  ),
                ),
              ),
            );
          }
          expect(publisher.accepted, hasLength(3));
          expect(fences, 1);
          expect(unsubscribed, 1);
          expect(publisher.receive, isNull);
          expect(publisher.pending, isNull);
          expect(deliverySessions, [directJson ? null : 'overflow-session']);
          expect(deliveryStreams, [!directJson]);
        },
      );
    }
  }
}
