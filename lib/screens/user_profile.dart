import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class OtherUserProfilePage extends StatefulWidget {
  final String userId;

  const OtherUserProfilePage({
    super.key,
    required this.userId,
  });

  @override
  State<OtherUserProfilePage> createState() =>
      _OtherUserProfilePageState();
}

class _OtherUserProfilePageState
    extends State<OtherUserProfilePage> {
  // =====================================================
  // KONVERSI MEDIA LIST
  // =====================================================

  List<Map<String, dynamic>> _convertMediaList(
    dynamic value,
  ) {
    if (value == null || value is! List) {
      return [];
    }

    return value
        .whereType<Map>()
        .map(
          (item) => Map<String, dynamic>.from(
            item,
          ),
        )
        .toList();
  }

// =====================================================
// FORMAT WAKTU POSTINGAN
// =====================================================

String _formatPostTime(
  dynamic createdAt,
) {
  if (createdAt == null) {
    return '';
  }

  DateTime? postTime;

  if (createdAt is Timestamp) {
    postTime = createdAt.toDate();
  } else if (createdAt is DateTime) {
    postTime = createdAt;
  }

  if (postTime == null) {
    return '';
  }

  final now = DateTime.now();
  final difference = now.difference(postTime);

  if (difference.inSeconds < 60) {
    return 'Baru saja';
  }

  if (difference.inMinutes < 60) {
    return '${difference.inMinutes} menit yang lalu';
  }

  if (difference.inHours < 24) {
    return '${difference.inHours} jam yang lalu';
  }

  if (difference.inDays < 7) {
    return '${difference.inDays} hari yang lalu';
  }

  return '${postTime.day.toString().padLeft(2, '0')}/'
      '${postTime.month.toString().padLeft(2, '0')}/'
      '${postTime.year}';
}
  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .snapshots(),
      builder: (
        context,
        userSnapshot,
      ) {
        if (userSnapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (userSnapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Gagal memuat profil.',
              ),
            ),
          );
        }

        if (!userSnapshot.hasData ||
            !userSnapshot.data!.exists) {
          return const Scaffold(
            body: Center(
              child: Text(
                'User tidak ditemukan.',
              ),
            ),
          );
        }

        final userData =
            userSnapshot.data!.data() ?? {};

        final firstName =
            userData['firstName'] ?? '';

        final lastName =
            userData['lastName'] ?? '';

        final fullName =
            '$firstName $lastName'.trim();

        final email =
            userData['email'] ?? '';

        final bio =
            userData['bio'] ??
                'Belum ada bio';

        final profileImageUrl =
            userData['profileImageUrl'] ??
                '';

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            backgroundColor: Colors.white,

            // =====================================================
            // APP BAR
            // =====================================================

            appBar: AppBar(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              elevation: 0,

              leading: IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.black,
                ),
              ),

              title: Text(
                fullName.isEmpty
                    ? 'Profil Pengguna'
                    : fullName,
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            body: NestedScrollView(
              headerSliverBuilder: (
                context,
                innerBoxIsScrolled,
              ) {
                return [
                  // =====================================================
                  // HEADER PROFIL
                  // =====================================================

                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        const SizedBox(
                          height: 10,
                        ),

                        // =====================================================
                        // FOTO PROFIL
                        // =====================================================

                        CircleAvatar(
                          radius: 45,
                          backgroundImage:
                              profileImageUrl
                                      .toString()
                                      .isNotEmpty
                                  ? NetworkImage(
                                      profileImageUrl
                                          .toString(),
                                    )
                                  : const AssetImage(
                                      'assets/images/profile.jpg',
                                    ) as ImageProvider,
                        ),

                        const SizedBox(
                          height: 10,
                        ),

                        // =====================================================
                        // NAMA
                        // =====================================================

                        Text(
                          fullName.isEmpty
                              ? 'Pengguna CodeShare'
                              : fullName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(
                          height: 4,
                        ),

                        // =====================================================
                        // EMAIL
                        // =====================================================

                        if (email
                            .toString()
                            .isNotEmpty)
                          Text(
                            email.toString(),
                            style: const TextStyle(
                              color: Colors.grey,
                            ),
                          ),

                        const SizedBox(
                          height: 5,
                        ),

                        // =====================================================
                        // BIO
                        // =====================================================

                        Padding(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 30,
                          ),
                          child: Text(
                            bio.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ),

                        const SizedBox(
                          height: 20,
                        ),

                        // =====================================================
                        // JUMLAH POSTINGAN
                        // =====================================================

                        StreamBuilder<
                            QuerySnapshot<
                                Map<String,
                                    dynamic>>>(
                          stream: FirebaseFirestore
                              .instance
                              .collection('posts')
                              .where(
                                'userId',
                                isEqualTo:
                                    widget.userId,
                              )
                              .snapshots(),

                          builder: (
                            context,
                            snapshot,
                          ) {
                            final posts =
                                snapshot.data?.docs ??
                                    [];

                            return Column(
                              children: [
                                Text(
                                  '${posts.length}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),

                                const Text(
                                  'Posts',
                                  style: TextStyle(
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),

                        const SizedBox(
                          height: 20,
                        ),
                      ],
                    ),
                  ),

                  // =====================================================
                  // TAB BAR
                  // =====================================================

                  SliverPersistentHeader(
                    pinned: true,
                    delegate:
                        _OtherUserTabBarDelegate(
                      const TabBar(
                        labelColor:
                            Color(0xFF4F46E5),
                        unselectedLabelColor:
                            Colors.grey,
                        indicatorColor:
                            Color(0xFF4F46E5),
                        tabs: [
                          Tab(
                            text: 'Posts',
                          ),
                          Tab(
                            text:
                                'Photos & Videos',
                          ),
                        ],
                      ),
                    ),
                  ),
                ];
              },

              // =====================================================
              // TAB CONTENT
              // =====================================================

              body: TabBarView(
                children: [
                  _buildPostsTab(
                    profileImageUrl.toString(),
                  ),

                  _buildMediaTab(
                    profileImageUrl.toString(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // =====================================================
  // POSTS TAB
  // =====================================================

  Widget _buildPostsTab(
    String profileImageUrl,
  ) {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .where(
            'userId',
            isEqualTo: widget.userId,
          )
          .snapshots(),

      builder: (
        context,
        snapshot,
      ) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Gagal memuat postingan.',
            ),
          );
        }

        final posts =
            snapshot.data?.docs ?? [];

        if (posts.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada postingan.',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: posts.length,

          itemBuilder: (
            context,
            index,
          ) {
            final post =
                posts[index].data();

            return _buildPostCard(
              post,
              profileImageUrl,
            );
          },
        );
      },
    );
  }

  // =====================================================
  // POST CARD
  // =====================================================

  Widget _buildPostCard(
    Map<String, dynamic> post,
    String profileImageUrl,
  ) {
    final authorName =
        post['authorName'] ??
            'Pengguna CodeShare';

    final description =
        post['description'] ??
            '';

    final category =
        post['category'] ??
            'Umum';

final postTime =
    _formatPostTime(
      post['createdAt']
    );

    final mediaList =
        _convertMediaList(
      post['mediaList'],
    );

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Padding(
          padding:
              const EdgeInsets.all(15),

          child: Row(
            children: [
              // =====================================================
              // FOTO PROFIL POSTINGAN
              // MENGGUNAKAN FOTO PROFIL YANG SAMA
              // =====================================================

              CircleAvatar(
                radius: 20,

                backgroundImage:
                    profileImageUrl.isNotEmpty
                        ? NetworkImage(
                            profileImageUrl,
                          )
                        : const AssetImage(
                            'assets/images/profile.jpg',
                          ) as ImageProvider,
              ),

              const SizedBox(
                width: 10,
              ),

              Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    authorName.toString(),

                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(
                    height: 3,
                  ),
                Row(
                  children:[
                  Text(
                    category.toString(),

                    style:
                        const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  if (postTime.isNotEmpty) ...[
                    const Text(
                     ' • ', 
                     style: TextStyle(
          color: Colors.grey,
          fontSize: 12,
          ),
      ),

      Text(
        postTime,

        style: const TextStyle(
          color: Colors.grey,
          fontSize: 12,
        ),
      ),
    ],
  ],
),
                ],
              ),
            ],
          ),
        ),

        if (description
            .toString()
            .isNotEmpty)
          Padding(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 15,
            ),

            child: Text(
              description.toString(),

              style:
                  const TextStyle(
                fontSize: 15,
              ),
            ),
          ),

        const SizedBox(
          height: 10,
        ),

        _buildPostMedia(
          mediaList,
        ),

        const SizedBox(
          height: 10,
        ),

        const Divider(
          height: 1,
        ),
      ],
    );
  }

  // =====================================================
  // MEDIA POST
  // =====================================================

  Widget _buildPostMedia(
    List<Map<String, dynamic>>
        mediaList,
  ) {
    if (mediaList.isEmpty) {
      return const SizedBox();
    }

    return SizedBox(
      height: 400,

      child: PageView.builder(
        itemCount:
            mediaList.length,

        itemBuilder: (
          context,
          index,
        ) {
          final media =
              mediaList[index];

          final mediaUrl =
              media['mediaUrl']
                      ?.toString() ??
                  '';

          final mediaType =
              media['mediaType']
                      ?.toString() ??
                  'image';

          if (mediaType ==
              'video') {
            return OtherUserVideoPlayer(
              videoUrl: mediaUrl,
            );
          }

          return Image.network(
            mediaUrl,

            width:
                double.infinity,

            fit: BoxFit.contain,

            errorBuilder: (
              context,
              error,
              stackTrace,
            ) {
              return const Center(
                child: Text(
                  'Gagal memuat gambar.',
                ),
              );
            },
          );
        },
      ),
    );
  }

  // =====================================================
  // PHOTOS & VIDEOS TAB
  // =====================================================

  Widget _buildMediaTab(
    String profileImageUrl,
  ) {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .where(
            'userId',
            isEqualTo: widget.userId,
          )
          .snapshots(),

      builder: (
        context,
        snapshot,
      ) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final posts =
            snapshot.data?.docs ?? [];

        final List<
                Map<String, dynamic>>
            allMedia = [];

        for (final document
            in posts) {
          final post =
              document.data();

          final mediaList =
              _convertMediaList(
            post['mediaList'],
          );

          for (final media
              in mediaList) {
            allMedia.add({
              'post': post,

              'mediaUrl':
                  media['mediaUrl']
                      ?.toString() ??
                      '',

              'mediaType':
                  media['mediaType']
                      ?.toString() ??
                      'image',
            });
          }
        }

        if (allMedia.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada foto atau video.',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),
          );
        }

        return GridView.builder(
          padding:
              const EdgeInsets.all(2),

          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 2,
            mainAxisSpacing: 2,
            childAspectRatio: 0.75,
          ),

          itemCount:
              allMedia.length,

          itemBuilder: (
            context,
            index,
          ) {
            final media =
                allMedia[index];

            final mediaUrl =
                media['mediaUrl']
                    .toString();

            final mediaType =
                media['mediaType']
                    .toString();

            return GestureDetector(
              onTap: () {
                _showPostDetail(
                  media['post'],
                  profileImageUrl,
                );
              },

              child: Stack(
                fit: StackFit.expand,

                children: [
                  if (mediaType ==
                      'video')
                    Container(
                      color: Colors.black,

                      child:
                          const Center(
                        child: Icon(
                          Icons
                              .play_circle_fill,
                          color:
                              Colors.white,
                          size: 40,
                        ),
                      ),
                    )

                  else
                    Image.network(
                      mediaUrl,

                      fit: BoxFit.cover,

                      errorBuilder: (
                        context,
                        error,
                        stackTrace,
                      ) {
                        return Container(
                          color: Colors
                              .grey
                              .shade300,

                          child:
                              const Icon(
                            Icons
                                .image_not_supported,
                          ),
                        );
                      },
                    ),

                  if (mediaType ==
                      'video')
                    const Positioned(
                      right: 5,
                      bottom: 5,

                      child: Icon(
                        Icons.videocam,

                        color:
                            Colors.white,
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // =====================================================
  // DETAIL POSTINGAN
  // =====================================================

  void _showPostDetail(
    Map<String, dynamic> post,
    String profileImageUrl,
  ) {
    final description =
        post['description'] ??
            '';

    final category =
        post['category'] ??
            'Umum';

    final mediaList =
        _convertMediaList(
      post['mediaList'],
    );

    showModalBottomSheet(
      context: context,

      isScrollControlled: true,

      backgroundColor:
          Colors.white,

      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,

          initialChildSize:
              0.85,

          maxChildSize:
              0.95,

          builder: (
            context,
            scrollController,
          ) {
            return ListView(
              controller:
                  scrollController,

              children: [
                Padding(
                  padding:
                      const EdgeInsets.all(
                    15,
                  ),

                  child: Row(
                    children: [
                      // =====================================================
                      // FOTO PROFIL DETAIL POSTINGAN
                      // MENGGUNAKAN FOTO PROFIL YANG SAMA
                      // =====================================================

                      CircleAvatar(
                        backgroundImage:
                            profileImageUrl
                                    .isNotEmpty
                                ? NetworkImage(
                                    profileImageUrl,
                                  )
                                : const AssetImage(
                                    'assets/images/profile.jpg',
                                  ) as ImageProvider,
                      ),

                      const SizedBox(
                        width: 10,
                      ),

                      Text(
                        post['authorName']
                                ?.toString() ??
                            'Pengguna CodeShare',

                        style:
                            const TextStyle(
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 15,
                  ),

                  child: Text(
                    category.toString(),

                    style:
                        const TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ),

                const SizedBox(
                  height: 10,
                ),

                if (description
                    .toString()
                    .isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.all(
                      15,
                    ),

                    child: Text(
                      description.toString(),

                      style:
                          const TextStyle(
                        fontSize: 16,
                      ),
                    ),
                  ),

                SizedBox(
                  height: 400,

                  child:
                      PageView.builder(
                    itemCount:
                        mediaList.length,

                    itemBuilder: (
                      context,
                      index,
                    ) {
                      final media =
                          mediaList[index];

                      final mediaUrl =
                          media['mediaUrl']
                                  ?.toString() ??
                              '';

                      final mediaType =
                          media['mediaType']
                                  ?.toString() ??
                              'image';

                      if (mediaType ==
                          'video') {
                        return OtherUserVideoPlayer(
                          videoUrl:
                              mediaUrl,
                        );
                      }

                      return Image.network(
                        mediaUrl,

                        fit:
                            BoxFit.contain,
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// =====================================================
// TAB BAR DELEGATE
// =====================================================

class _OtherUserTabBarDelegate
    extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _OtherUserTabBarDelegate(
    this.tabBar,
  );

  @override
  double get minExtent =>
      tabBar.preferredSize.height;

  @override
  double get maxExtent =>
      tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: Colors.white,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(
    covariant
        _OtherUserTabBarDelegate
            oldDelegate,
  ) {
    return false;
  }
}

// =====================================================
// VIDEO PLAYER
// =====================================================

class OtherUserVideoPlayer
    extends StatefulWidget {
  final String videoUrl;

  const OtherUserVideoPlayer({
    super.key,
    required this.videoUrl,
  });

  @override
  State<OtherUserVideoPlayer>
      createState() =>
          _OtherUserVideoPlayerState();
}

class _OtherUserVideoPlayerState
    extends State<
        OtherUserVideoPlayer> {
  VideoPlayerController?
      _controller;

  @override
  void initState() {
    super.initState();

    _initializeVideo();
  }

  Future<void>
      _initializeVideo() async {
    final controller =
        VideoPlayerController.networkUrl(
      Uri.parse(
        widget.videoUrl,
      ),
    );

    _controller =
        controller;

    try {
      await controller.initialize();

      if (!mounted) return;

      setState(() {});
    } catch (e) {
      debugPrint(
        'Gagal memuat video: $e',
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();

    super.dispose();
  }

  void _toggleVideo() {
    final controller =
        _controller;

    if (controller == null ||
        !controller
            .value
            .isInitialized) {
      return;
    }

    if (controller
        .value
        .isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }

    setState(() {});
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final controller =
        _controller;

    if (controller == null ||
        !controller
            .value
            .isInitialized) {
      return const Center(
        child:
            CircularProgressIndicator(),
      );
    }

    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onTap:
                _toggleVideo,

            child: Stack(
              alignment:
                  Alignment.center,

              children: [
                AspectRatio(
                  aspectRatio:
                      controller
                          .value
                          .aspectRatio,

                  child:
                      VideoPlayer(
                    controller,
                  ),
                ),

                Icon(
                  controller
                          .value
                          .isPlaying
                      ? Icons
                          .pause_circle_filled
                      : Icons
                          .play_circle_fill,

                  color:
                      Colors.white,

                  size: 65,
                ),
              ],
            ),
          ),
        ),

        VideoProgressIndicator(
          controller,

          allowScrubbing:
              true,
        ),
      ],
    );
  }
}