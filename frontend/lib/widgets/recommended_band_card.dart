import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:frontend/clients/bands_client.dart';

class RecommendedBandCard extends StatelessWidget {
  final int bandId;
  final String name;
  final String? profilePicUrl;
  final String genre;

  const RecommendedBandCard({
    super.key,
    required this.bandId,
    required this.name,
    this.profilePicUrl,
    required this.genre,
  });

  static const Color orange = Color(0xFFFF7A00);
  static const Color cardColor = Color(0xFF202026);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          (profilePicUrl != null && profilePicUrl!.isNotEmpty)
              ? ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: profilePicUrl!,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    memCacheWidth: 128,
                    maxWidthDiskCache: 128,
                    placeholder: (context, url) => const SizedBox(
                      width: 20,
                      height: 20,
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                    errorWidget: (context, url, error) => const Icon(Icons.groups, color: Colors.white),
                  ),
                )
              : const CircleAvatar(
                  radius: 28,
                  child: Icon(Icons.groups, color: Colors.white),
                ),
          const SizedBox(height: 8),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(genre, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 6),
          ElevatedButton(
            onPressed: () async {
              try {
                await BandsClient.instance.createJoinRequest(bandId);
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Join request sent')));
              } catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: orange, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), minimumSize: const Size(0, 36)),
            child: const Text('Join', style: TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
