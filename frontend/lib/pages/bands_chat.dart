import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/io.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:frontend/clients/bands_client.dart';
import 'package:frontend/helpers/alert_helper.dart';
import 'package:frontend/models/message_models.dart';
import 'package:frontend/services/chat_notification_service.dart';
import 'package:frontend/services/token_storage.dart';
import 'package:frontend/widgets/message_card.dart';

class BandsChatPage extends StatefulWidget {
  final int bandId;
  final String bandName;
  final String? bandProfilePicUrl;

  const BandsChatPage({
    super.key,
    required this.bandId,
    required this.bandName,
    required this.bandProfilePicUrl,
  });

  @override
  State<BandsChatPage> createState() => _BandsChatPageState();
}

class _BandsChatPageState extends State<BandsChatPage> {
  static const Color cardColor = Color(0xFF202026);
  static const Color orange = Color(0xFFFF7A00);
  static const Color secondaryText = Color(0xFFBDB8C9);

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  final storage = const FlutterSecureStorage();

  int? _currentUserId;
  IOWebSocketChannel? _channel;
  bool _loading = true;
  bool _isConnected = false;
  bool _sending = false;
  StreamSubscription<ChatNotification>? _notificationSub;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await _loadCurrentUserId();
    await _fetchMessages();
    await _connectWebSocket();
    _notificationSub = ChatNotificationService.instance.onNewMessage.listen(_handleChatNotification);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadCurrentUserId() async {
    final id = await TokenStorage.getMusicianId();
    if (mounted) setState(() => _currentUserId = id);
  }

  Future<void> _fetchMessages() async {
    try {
      final responses = await BandsClient.instance.getBandMessages(widget.bandId);
      if (mounted) {
        setState(() {
          _messages.clear();
          _messages.addAll(responses.map((r) => r.toChatMessage()));
        });
      }
    } catch (e) {
      debugPrint('Failed to fetch messages: $e');
    }
  }

  Future<void> _connectWebSocket() async {
    final token = await TokenStorage.getMusicianToken();
    if (token == null) return;

    final baseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://bandbunker.onrender.com/',
    );
    final wsUrl = baseUrl.replaceFirst('https://', 'wss://').replaceAll(RegExp(r'/+$'), '')
        + '/bands/${widget.bandId}/chat?token=$token';

    try {
      final channel = IOWebSocketChannel.connect(Uri.parse(wsUrl));
      _channel = channel;

      channel.stream.listen(
        (data) {
          final json = jsonDecode(data) as Map<String, dynamic>;
          if (json['error'] != null) return;
          final msg = MessageResponse.fromJson(json);
          if (!mounted) return;
          setState(() {
            _messages.add(msg.toChatMessage());
            _scrollToBottom();
          });
        },
        onError: (e) {
          debugPrint('WebSocket error: $e');
          if (mounted) setState(() => _isConnected = false);
        },
        onDone: () {
          debugPrint('WebSocket done');
          if (mounted) setState(() => _isConnected = false);
        },
      );

      if (mounted) setState(() => _isConnected = true);
    } catch (e) {
      debugPrint('WebSocket connection failed: $e');
      if (mounted) setState(() => _isConnected = false);
    }
  }

  void _handleChatNotification(ChatNotification notif) {
    if (!mounted) return;
    if (notif.bandId == widget.bandId) {
      // Same band - already handled via local WebSocket listener
      return;
    }
    // Different band - show notification via AlertHelper
    if (notif.senderId != _currentUserId) {
      AlertHelper.success(context, 'New message from ${notif.senderName} in ${notif.bandName}');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty || !_isConnected || _channel == null) return;

    setState(() => _sending = true);
    _messageController.clear();

    try {
      _channel!.sink.add(jsonEncode({'content': content}));
    } catch (e) {
      debugPrint('Failed to send message: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _notificationSub?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    _channel?.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFF303039),
              backgroundImage: widget.bandProfilePicUrl != null
                  ? CachedNetworkImageProvider(widget.bandProfilePicUrl!)
                  : null,
              child: widget.bandProfilePicUrl == null
                  ? const Icon(Icons.groups, color: orange, size: 20)
                  : null,
            ),
            const SizedBox(height: 4),
            Text(
              widget.bandName,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        actions: [
          Icon(
            _isConnected ? Icons.circle : Icons.circle_outlined,
            color: _isConnected ? Colors.green : Colors.grey,
            size: 10,
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: orange))
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(12),
                    reverse: false,
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      return MessageCard(
                        message: _messages[index],
                        currentUserId: _currentUserId ?? 0,
                      );
                    },
                  ),
                ),
                const Divider(color: Colors.white12, height: 1),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  color: const Color(0xFF121212),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            hintStyle: const TextStyle(color: secondaryText, fontSize: 14),
                            filled: true,
                            fillColor: cardColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          maxLines: null,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: orange,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: _sending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(Colors.white),
                                  ),
                                )
                              : const Icon(Icons.send, color: Colors.white, size: 20),
                          onPressed: _sendMessage,
                          padding: const EdgeInsets.all(8),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 50,)
              ],
            ),
    );
  }
}
