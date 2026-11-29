import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:frontend/clients/bands_client.dart';

class RecommendedMusicianCard extends StatelessWidget {
  final int musicianId;
  final String name;
  final String? profilePicUrl;
  final VoidCallback onProfileTap;

  const RecommendedMusicianCard({
    super.key,
    required this.musicianId,
    required this.name,
    this.profilePicUrl,
    required this.onProfileTap,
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
                    errorWidget: (context, url, error) => const Icon(Icons.person_outline, color: Colors.white),
                  ),
                )
              : const CircleAvatar(
                  radius: 28,
                  child: Icon(Icons.person_outline, color: Colors.white),
                ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onProfileTap,
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 6),
          ElevatedButton(
            onPressed: () async {
              try {
                await BandsClient.instance.sendInvite(musicianId);
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invite sent')));
              } catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: orange, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), minimumSize: const Size(0, 36)),
            child: const Text('Invite', style: TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
