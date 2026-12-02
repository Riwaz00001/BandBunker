import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:frontend/clients/bands_client.dart';
import 'package:frontend/helpers/alert_helper.dart';
import 'package:frontend/models/band_models.dart';
import 'package:frontend/pages/bands_chat.dart';
import 'package:frontend/services/chat_notification_service.dart';
import 'package:frontend/services/token_storage.dart';

class ChatsPage extends StatefulWidget {
  const ChatsPage({super.key});

  @override
  State<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<ChatsPage> {
  static const Color orange = Color(0xFFFF7A00);
  static const Color background = Color(0xFF121212);

  List<Band> _bands = [];
  bool _loading = true;
  int? _currentUserId;
  StreamSubscription<ChatNotification>? _notificationSub;

  @override
  void initState() {
    super.initState();
    _loadBands();
    _loadCurrentUserId();
    _notificationSub = ChatNotificationService.instance.onNewMessage.listen(_handleChatNotification);
  }

  Future<void> _loadBands() async {
    try {
      final bands = await BandsClient.instance.getMyBands();
      if (mounted) {
        setState(() {
          _bands = bands;
          _loading = false;
        });
        for (final band in bands) {
          ChatNotificationService.instance.connectToBand(band.bandId, band.bandName);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadCurrentUserId() async {
    final id = await TokenStorage.getMusicianId();
    if (mounted) setState(() => _currentUserId = id);
  }

  void _handleChatNotification(ChatNotification notif) {
    if (!mounted) return;
    if (notif.senderId == _currentUserId) return;
    AlertHelper.success(context, 'New message from ${notif.senderName} in ${notif.bandName}');
  }

  @override
  void dispose() {
    _notificationSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Band Chats',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: orange))
          : _bands.isEmpty
              ? const Center(child: Text('No band chats yet', style: TextStyle(color: Colors.white)))
              : ListView.builder(
                  itemCount: _bands.length,
                  itemBuilder: (context, index) {
                    final band = _bands[index];
                    return _BandChatCard(band: band, onTap: () => _navigateToChat(band));
                  },
                ),
    );
  }

  void _navigateToChat(Band band) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BandsChatPage(
          bandId: band.bandId,
          bandName: band.bandName,
          bandProfilePicUrl: band.profilePicUrl,
        ),
      ),
    );
  }
}

class _BandChatCard extends StatelessWidget {
  final Band band;
  final VoidCallback onTap;

  const _BandChatCard({
    super.key,
    required this.band,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF202026),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: band.profilePicUrl != null
                    ? CachedNetworkImage(
                        imageUrl: band.profilePicUrl!,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        memCacheWidth: 256,
                        maxWidthDiskCache: 256,
                        placeholder: (context, url) => Container(
                          width: 64,
                          height: 64,
                          color: const Color(0xFF303039),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFFFF7A00),
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, stackTrace) => Container(
                          width: 64,
                          height: 64,
                          color: const Color(0xFF303039),
                          child: const Icon(
                            Icons.groups,
                            color: Color(0xFFBDB8C9),
                            size: 32,
                          ),
                        ),
                      )
                    : Container(
                        width: 64,
                        height: 64,
                        color: const Color(0xFF303039),
                        child: const Icon(
                          Icons.groups,
                          color: Color(0xFFBDB8C9),
                          size: 32,
                        ),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      band.bandName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      band.genre,
                      style: const TextStyle(
                        color: Color(0xFFBDB8C9),
                        fontSize: 13,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
