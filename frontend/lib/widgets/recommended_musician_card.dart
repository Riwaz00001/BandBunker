import 'package:flutter/material.dart';
import 'package:frontend/clients/bands_client.dart';

class RecommendedMusicianCard extends StatelessWidget {
  final int musicianId;
  final String name;
  final String? profilePicUrl;

  const RecommendedMusicianCard({
    super.key,
    required this.musicianId,
    required this.name,
    this.profilePicUrl,
  });

  static const Color orange = Color(0xFFFF7A00);
  static const Color cardColor = Color(0xFF202026);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundImage: (profilePicUrl != null && profilePicUrl!.isNotEmpty) ? NetworkImage(profilePicUrl!) : null,
            child: (profilePicUrl == null || profilePicUrl!.isEmpty) ? const Icon(Icons.person_outline, color: Colors.white) : null,
          ),
          const SizedBox(height: 8),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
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
            style: ElevatedButton.styleFrom(backgroundColor: orange, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), minimumSize: const Size(0, 28)),
            child: const Text('Invite', style: TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }
}
