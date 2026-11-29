import 'discover_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'bands_page.dart';
import 'rooms_page.dart';
import 'myprofile_view.dart';
import 'invites_page.dart';
import 'band_profile_page.dart';
import 'profile_page.dart';
import 'package:frontend/clients/bands_client.dart';
import 'package:frontend/clients/musician_client.dart';
import 'package:frontend/widgets/recommended_band_card.dart';
import 'package:frontend/widgets/recommended_musician_card.dart';
import 'package:frontend/widgets/post_card.dart';
import 'package:frontend/widgets/band_post_card.dart';
import 'package:frontend/models/musician_models.dart';
import 'package:frontend/models/band_models.dart';
import 'package:frontend/services/token_storage.dart';

enum _FeedType { musician, band }

class _FeedItem {
  final _FeedType type;
  final Post? post;
  final BandPost? bandPost;
  _FeedItem.musician(this.post) : type = _FeedType.musician, bandPost = null;
  _FeedItem.band(this.bandPost) : type = _FeedType.band, post = null;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const Color orange = Color(0xFFFF7A00);
  static const Color background = Colors.black;
  static const Color cardColor = Color(0xFF202026);
  static const Color secondaryText = Color(0xFFBDB8C9);

  int selectedIndex = 0;
  String? _profilePicUrl;
  bool _profileLoading = false;
  List<Map<String, dynamic>> _suggested = [];
  bool _suggestedLoading = false;
  List<Map<String, dynamic>> _suggestedBands = [];
  bool _suggestedBandsLoading = false;

  List<_FeedItem> _feed = [];
  bool _feedLoading = false;

  List<Map<String, dynamic>> _searchResults = [];
  bool _searchLoading = false;
  int _searchRequestId = 0;

  @override
  void initState() {
    super.initState();
    _loadProfilePic();
    _loadSuggested();
    _loadFeed();
  }

  Future<void> _loadSuggested() async {
    setState(() => _suggestedLoading = true);
    try {
      final data = await MusicianClient.instance.getSuggestedMusicians();
      if (mounted) setState(() => _suggested = data.take(4).toList());
    } catch (_) {}
    finally {
      if (mounted) setState(() => _suggestedLoading = false);
    }
  }

  Future<void> _loadFeed() async {
    setState(() => _feedLoading = true);
    try {
      final results = await Future.wait([
        MusicianClient.instance.getAllPosts(),
        BandsClient.instance.getAllBandPosts(),
      ]);
      final musicianPosts = results[0] as List<Post>;
      final bandPosts = results[1] as List<BandPost>;
      final items = <_FeedItem>[
        ...musicianPosts.map((p) => _FeedItem.musician(p)),
        ...bandPosts.map((p) => _FeedItem.band(p)),
      ]..sort((a, b) {
          final da = a.type == _FeedType.musician ? a.post!.createdAt : a.bandPost!.createdAt;
          final db = b.type == _FeedType.musician ? b.post!.createdAt : b.bandPost!.createdAt;
          return db.compareTo(da);
        });
      if (mounted) setState(() => _feed = items);
    } catch (_) {}
    finally {
      if (mounted) setState(() => _feedLoading = false);
    }
  }

  Future<void> _searchMusicians(String query) async {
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
      final results = await MusicianClient.instance.searchMusicians(query.trim());
      if (mounted && requestId == _searchRequestId) setState(() => _searchResults = results);
    } catch (_) {
      if (mounted && requestId == _searchRequestId) setState(() => _searchResults = []);
    } finally {
      if (mounted && requestId == _searchRequestId) setState(() => _searchLoading = false);
    }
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

  List<Widget> get _pages => [
    buildHomeContent(),
    DiscoverPage(
      onProfileTap: () => setState(() => selectedIndex = 4),
    ),
    BandsPage(
      onProfileTap: () => setState(() => selectedIndex = 4),
    ),
    RoomsPage(
      onProfileTap: () => setState(() => selectedIndex = 4),
    ),
    const MyProfileView(),
  ];

  final TextEditingController searchController =
  TextEditingController();

  final List<String> pageTitles = [
    'Home',
    'Discover',
    'Bands',
    'Rooms',
    'Profile',
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Widget buildHomeContent() {
    return SingleChildScrollView(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top App Header
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 15,
          ),
          child: Row(
            children: [
              // Band Bunker Logo
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/images/band_bunker_logo.jpeg',
                  width: 55,
                  height: 55,
                  fit: BoxFit.contain,
                ),
              ),

              const SizedBox(width: 15),

              // App Name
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
                      'HOME',
                      style: TextStyle(
                        color: orange,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              // Profile Icon
              GestureDetector(
                onTap: () {
                  setState(() {
                    selectedIndex = 4;
                  });
                },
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
                                  Icons.person_outline,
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
                                Icons.person_outline,
                                color: Colors.white,
                                size: 28,
                              ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 25),

        // Welcome Text
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome to Band Bunker',
                style: TextStyle(
                  color: Color(0xFFE8E4F0),
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 7),
              Text(
                'Ready to make some noise?',
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),

        // Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
            child: TextField(
            controller: searchController,
            onChanged: _searchMusicians,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Search musicians',
              hintStyle: const TextStyle(
                color: secondaryText,
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.search,
                color: secondaryText,
                size: 27,
              ),
              suffixIcon: IconButton(
                onPressed: () {
                  // Search filters can be added later.
                },
                icon: const Icon(
                  Icons.tune,
                  color: secondaryText,
                ),
              ),
              filled: true,
              fillColor: cardColor,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 20,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),

        const SizedBox(height: 25),

        // Search Results (single match)
        if (_searchLoading)
          const Center(child: CircularProgressIndicator(color: orange))
        else if (_searchResults.isNotEmpty)
          ..._searchResults.take(1).map((m) {
            final id = m['musician_id'] is int ? m['musician_id'] as int : int.tryParse(m['musician_id'].toString()) ?? 0;
            final name = m['name']?.toString() ?? '';
            final pic = m['profile_pic_url']?.toString();
            final cardWidth = MediaQuery.of(context).size.width - 44;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: SizedBox(
                width: cardWidth,
                child: RecommendedMusicianCard(
                  musicianId: id,
                  name: name,
                  profilePicUrl: pic,
                  width: cardWidth,
                  onProfileTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ProfilePage(musicianId: id)),
                  ),
                ),
              ),
            );
          }),

        // Recommended For You
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Text(
            'Recommended For You',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            itemCount: _suggested.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final m = _suggested[i];
              final name = m['name']?.toString() ?? '';
              final pic = m['profile_pic_url']?.toString();
              final id = m['musician_id'] is int ? m['musician_id'] as int : int.tryParse(m['musician_id'].toString()) ?? 0;
              return RecommendedMusicianCard(
                musicianId: id,
                name: name,
                profilePicUrl: pic,
                onProfileTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ProfilePage(musicianId: id)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 25),
        buildPostsSection(),
      ],
    ),
    );
  }

  Widget buildPostsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Text(
            'Posts for you',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        if (_feedLoading)
          const Center(child: CircularProgressIndicator(color: orange))
        else if (_feed.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 22),
            child: Text('No posts yet', style: TextStyle(color: secondaryText, fontSize: 14)),
          )
        else
          Column(
            children: List.generate(_feed.length, (i) {
              final item = _feed[i];
              return Column(
                children: [
                  if (item.type == _FeedType.musician) PostCard(post: item.post!),
                  if (item.type == _FeedType.band) BandPostCard(post: item.bandPost!),
                  const SizedBox(height: 16),
                ],
              );
            }),
          ),
      ],
    );
  }

  Widget buildOtherPage(String title) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selectedIndex == 1
                ? Icons.explore_outlined
                : selectedIndex == 2
                ? Icons.groups_outlined
                : selectedIndex == 3
                ? Icons.meeting_room_outlined
                : Icons.person_outline,
            color: orange,
            size: 65,
          ),
          const SizedBox(height: 15),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'This page will be developed next.',
            style: TextStyle(
              color: secondaryText,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: _pages,
        ),
      ),

      // Bottom Navigation Bar
      bottomNavigationBar: NavigationBar(
        height: 75,
        backgroundColor: const Color(0xFF121218),
        indicatorColor: orange.withOpacity(0.12),
        selectedIndex: selectedIndex,

        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },

        labelBehavior:
        NavigationDestinationLabelBehavior.alwaysShow,

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Bands',
          ),
          NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            selectedIcon: Icon(Icons.meeting_room),
            label: 'Rooms',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
