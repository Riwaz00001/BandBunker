
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:frontend/pages/create_band.dart';
import 'package:frontend/pages/invites_page.dart';
import 'package:frontend/pages/band_profile_page.dart';
import 'package:frontend/pages/chats.dart';
import 'package:frontend/widgets/band_card.dart';
import 'package:frontend/widgets/band_post_card.dart';
import 'package:frontend/models/band_models.dart';
import 'package:frontend/clients/bands_client.dart';
import 'package:frontend/clients/musician_client.dart';
import 'package:frontend/services/chat_notification_service.dart';
import 'package:frontend/services/token_storage.dart';
import 'package:frontend/helpers/alert_helper.dart';

class BandsPage extends StatefulWidget {
  final VoidCallback onProfileTap;

  const BandsPage({
    super.key,
    required this.onProfileTap,
  });
  @override
  State<BandsPage> createState() => _BandsPageState();
}

class _BandsPageState extends State<BandsPage> {
  static const Color orange = Color(0xFFFF7A00);
  static const Color cardColor = Color(0xFF202026);
  static const Color secondaryText = Color(0xFFBDB8C9);

  final TextEditingController searchController = TextEditingController();

  List<Band> _searchResults = [];
  bool _searchLoading = false;
  int _searchRequestId = 0;

  List<Band> myBands = [];
  List<BandPost> _bandPosts = [];
  bool isLoadingBands = true;
  int? myMusicianId;
  int _inviteCount = 0;
  String? _profilePicUrl;
  bool _profileLoading = false;
  int? _currentUserId;
  StreamSubscription<ChatNotification>? _notificationSub;

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadProfilePic();
    _loadCurrentUserId();
    _notificationSub = ChatNotificationService.instance.onNewMessage.listen(_handleChatNotification);
  }

  Future<void> _loadProfilePic() async {
    setState(() => _profileLoading = true);
    try {
      final profile = await MusicianClient.instance.getProfile();
      if (mounted) {
        setState(() => _profilePicUrl = profile.profilePicUrl);
      }
    } catch (_) {}
    finally {
      if (mounted) setState(() => _profileLoading = false);
    }
  }

  Future<void> _loadData() async {
    await _loadMyMusicianId();
    await Future.wait([
      _loadMyBands(),
      _loadInviteCount(),
      _loadBandPosts(),
    ]);
  }

  Future<void> _loadBandPosts() async {
    try {
      final posts = await BandsClient.instance.getAllBandPosts();
      if (mounted) setState(() => _bandPosts = posts);
    } catch (_) {}
  }

  Future<void> _loadMyMusicianId() async {
    final id = await TokenStorage.getMusicianId();
    if (mounted) setState(() => myMusicianId = id);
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

  Future<void> _loadMyBands() async {
    try {
      final bands = await BandsClient.instance.getMyBands();
      if (!mounted) return;
      setState(() {
        myBands = bands;
      });
      for (final band in bands) {
        ChatNotificationService.instance.connectToBand(band.bandId, band.bandName);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load bands: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoadingBands = false;
        });
      }
    }
  }

  Future<void> _loadInviteCount() async {
    try {
      final invites = await BandsClient.instance.getInvites();
      if (mounted) {
        setState(() => _inviteCount = invites.length);
      }
    } catch (_) {}
  }

  Future<void> _searchBands(String query) async {
    final requestId = ++_searchRequestId;
    if (query.trim().isEmpty) {
      if (mounted) setState(() {
        _searchResults = [];
        _searchLoading = false;
      });
      return;
    }
    setState(() => _searchLoading = true);
    try {
      final results = await BandsClient.instance.searchBands(query.trim());
      if (mounted && requestId == _searchRequestId) setState(() => _searchResults = results);
    } catch (_) {
      if (mounted && requestId == _searchRequestId) setState(() => _searchResults = []);
    } finally {
      if (mounted && requestId == _searchRequestId) setState(() => _searchLoading = false);
    }
  }

  Band? get _ownedBand {
    try {
      return myBands.firstWhere((b) => b.ownerId == myMusicianId);
    } catch (_) {
      return null;
    }
  }

  List<Band> get _joinedBands => myBands.where((b) => b.ownerId != myMusicianId).toList();

  @override
  void dispose() {
    _notificationSub?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Widget buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 15,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/images/band_bunker_logo.jpeg',
              width: 55,
              height: 55,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 15),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BAND BUNKER',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'BANDS',
                  style: TextStyle(
                    color: orange,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          // Invites button
          Stack(
            children: [
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const InvitesPage()),
                  ).then((_) {
                    _loadMyBands();
                    _loadInviteCount();
                  });
                },
                icon: const Icon(Icons.notifications_outlined, color: Colors.white, size: 28),
                tooltip: 'Invites',
              ),
              if (_inviteCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      _inviteCount > 9 ? '9+' : '$_inviteCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
              GestureDetector(
                onTap: widget.onProfileTap,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: orange,
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: _profilePicUrl != null &&
                            _profilePicUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: _profilePicUrl!,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            memCacheWidth: 256,
                            maxWidthDiskCache: 256,
                            placeholder: (context, url) => const SizedBox(
                              width: 20,
                              height: 20,
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, stackTrace) =>
                                const Icon(
                                  Icons.person_outlined,
                                  color: Colors.white,
                                  size: 28,
                                ),
                          )
                        : _profileLoading
                            ? const Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.person_outlined,
                                color: Colors.white,
                                size: 28,
                              ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget buildHeading() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 18),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'My Bands',
          style: TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: SizedBox(
        height: 46,
        child: TextField(
          controller: searchController,
          onChanged: _searchBands,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Search Bands',
            hintStyle: const TextStyle(
              color: secondaryText,
              fontSize: 13,
            ),
            prefixIcon: const Icon(
              Icons.search,
              color: secondaryText,
              size: 22,
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 42,
            ),
            suffixIcon: IconButton(
              constraints: const BoxConstraints(
                minWidth: 40,
                minHeight: 40,
              ),
              padding: EdgeInsets.zero,
              onPressed: () {
                // Advanced filters can be added later.
              },
              icon: const Icon(
                Icons.tune,
                color: secondaryText,
                size: 20,
              ),
            ),
            filled: true,
            fillColor: cardColor,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildSearchResults() {
    if (_searchLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 18),
        child: Center(child: CircularProgressIndicator(color: Color(0xFFFF7A00))),
      );
    }
    if (_searchResults.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Search Results',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemCount: _searchResults.length,
          itemBuilder: (context, index) {
            final band = _searchResults[index];
            return BandCard(
              band: band,
              isOwner: band.ownerId == myMusicianId,
            );
          },
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  // Create Band / My Band Button
  Widget buildMyBandButton() {
    if (isLoadingBands) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: null,
            style: ElevatedButton.styleFrom(
              backgroundColor: orange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const SizedBox(
              width: 23,
              height: 23,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          onPressed: () async {
            if (_ownedBand == null) {
              final result = await Navigator.push<Band>(
                context,
                MaterialPageRoute(
                  builder: (context) => const CreateBandPage(),
                ),
              );

              if (result != null && mounted) {
                setState(() {
                  myBands.insert(0, result);
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Band created successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            } else {
              final result = await Navigator.push<Band>(
                context,
                MaterialPageRoute(
                  builder: (context) => BandProfilePage(bandId: _ownedBand!.bandId),
                ),
              );

              if (result != null && mounted) {
                setState(() {
                  final idx = myBands.indexWhere((b) => b.bandId == result.bandId);
                  if (idx >= 0) myBands[idx] = result;
                });
              }
            }
          },
          icon: Icon(
            _ownedBand != null ? Icons.groups : Icons.add,
            size: 23,
          ),
          label: Text(
            _ownedBand != null ? 'My Band' : 'Create Band',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: orange,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildJoinedBandsSection() {
    if (_joinedBands.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Joined Bands',
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.message, color: orange, size: 26),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ChatsPage()),
                  );
                },
                tooltip: 'Band Chats',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemCount: _joinedBands.length,
            itemBuilder: (context, index) {
            final band = _joinedBands[index];
            return BandCard(
              band: band,
              isOwner: false,
              isMember: true,
            );
          },
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 35),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.groups_outlined,
              color: Colors.white24,
              size: 65,
            ),
            SizedBox(height: 15),
            Text(
              'No bands yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Create a band or accept an invite to get started.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: secondaryText,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadMyBands,
      color: orange,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildHeader(),
            const SizedBox(height: 10),

            buildHeading(),
            const SizedBox(height: 10),

            buildSearchBar(),
            const SizedBox(height: 13),

            buildSearchResults(),

            // Joined Bands section
            buildJoinedBandsSection(),

            // Create Band / My Band button
            buildMyBandButton(),
            const SizedBox(height: 18),

            if (isLoadingBands)
              const SizedBox(
                height: 220,
                child: Center(
                  child: CircularProgressIndicator(color: orange),
                ),
              )
            else if (myBands.isEmpty && _bandPosts.isEmpty)
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.35,
                child: buildEmptyState(),
              )
            else ...[
                if (myBands.isNotEmpty && _ownedBand != null)
                  BandCard(
                    band: _ownedBand!,
                    isOwner: true,
                  ),

                ..._bandPosts.map(
                      (post) => BandPostCard(post: post),
                ),
              ],

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
