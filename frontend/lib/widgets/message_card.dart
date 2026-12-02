import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/message_models.dart';

class MessageCard extends StatefulWidget {
  final ChatMessage message;
  final int currentUserId;

  const MessageCard({
    super.key,
    required this.message,
    required this.currentUserId,
  });

  @override
  State<MessageCard> createState() => _MessageCardState();
}

class _MessageCardState extends State<MessageCard> {
  static const Color cardColor = Color(0xFF202026);
  static const Color ownMessageColor = Color(0xFF4A4A5A);
  static const Color otherMessageColor = Color(0xFF303039);
  static const Color orange = Color(0xFFFF7A00);
  static const Color secondaryText = Color(0xFFBDB8C9);

  bool _isOwnMessage() => widget.message.senderId == widget.currentUserId;

  String _formatTime(DateTime time) {
    final utcTime = time.toUtc();
    final nepalTime = utcTime.add(const Duration(hours: 5, minutes: 45));
    return '${nepalTime.hour.toString().padLeft(2, '0')}:${nepalTime.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isOwn = _isOwnMessage();
    return Align(
      alignment: isOwn ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isOwn ? ownMessageColor : otherMessageColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isOwn ? const Radius.circular(16) : Radius.zero,
            bottomRight: isOwn ? Radius.zero : const Radius.circular(16),
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isOwn) ...[
                  ClipOval(
                    child: widget.message.senderProfilePicUrl != null
                        ? CachedNetworkImage(
                            imageUrl: widget.message.senderProfilePicUrl!,
                            width: 24,
                            height: 24,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              width: 24,
                              height: 24,
                              color: cardColor,
                            ),
                            errorWidget: (context, url, stack) => const Icon(Icons.person, color: secondaryText, size: 16),
                          )
                        : const Icon(Icons.person, color: secondaryText, size: 16),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  widget.message.senderName,
                  style: const TextStyle(
                    color: orange,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  _formatTime(widget.message.createdAt),
                  style: const TextStyle(
                    color: secondaryText,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              widget.message.content,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
