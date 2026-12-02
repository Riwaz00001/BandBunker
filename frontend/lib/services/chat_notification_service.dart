import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/io.dart';
import 'package:frontend/models/message_models.dart';
import 'package:frontend/services/token_storage.dart';

class ChatNotification {
  final int bandId;
  final String bandName;
  final int senderId;
  final String senderName;
  final String content;
  final DateTime createdAt;

  const ChatNotification({
    required this.bandId,
    required this.bandName,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.createdAt,
  });
}

class ChatNotificationService {
  static final ChatNotificationService instance = ChatNotificationService._();
  ChatNotificationService._();

  final StreamController<ChatNotification> _controller = StreamController<ChatNotification>.broadcast();
  Stream<ChatNotification> get onNewMessage => _controller.stream;

  final Map<int, IOWebSocketChannel> _channels = {};

  Future<void> connectToBand(int bandId, String bandName) async {
    final existing = _channels[bandId];
    if (existing != null) return;

    final token = await TokenStorage.getMusicianToken();
    if (token == null) {
      throw Exception('No auth token found');
    }

    final baseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://bandbunker.onrender.com/',
    );
    final wsUrl = baseUrl.replaceFirst('https://', 'wss://').replaceAll(RegExp(r'/+$'), '') + '/bands/$bandId/chat?token=$token';

    final channel = IOWebSocketChannel.connect(Uri.parse(wsUrl));
    _channels[bandId] = channel;

    channel.stream.listen(
      (data) {
        final json = jsonDecode(data) as Map<String, dynamic>;
        if (json['error'] != null) return;
        final msg = MessageResponse.fromJson(json);
        _controller.add(
          ChatNotification(
            bandId: msg.bandId,
            bandName: bandName,
            senderId: msg.senderId,
            senderName: msg.senderName,
            content: msg.content,
            createdAt: msg.createdAt,
          ),
        );
      },
      onError: (Object? e) => debugPrint('ChatNotificationService WebSocket error: $e'),
      onDone: () => debugPrint('ChatNotificationService WebSocket done'),
    );
  }

  Future<void> disconnectFromBand(int bandId) async {
    final channel = _channels.remove(bandId);
    try {
      channel?.sink.close();
    } catch (_) {}
  }

  bool isConnected(int bandId) => _channels.containsKey(bandId);

  Future<void> sendMessage(int bandId, String content) async {
    final channel = _channels[bandId];
    if (channel == null) {
      throw Exception('Not connected to band $bandId');
    }
    channel.sink.add(jsonEncode({'content': content}));
  }

  Future<void> dispose() async {
    for (final channel in _channels.values) {
      try {
        channel.sink.close();
      } catch (_) {}
    }
    _channels.clear();
    await _controller.close();
  }
}
