import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'edit_profile.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // =====================================================
  // LOGOUT
  // =====================================================

  Future<void> _confirmLogout() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Logout'),
          content: const Text(
            'Apakah Anda yakin ingin keluar?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text(
                'Tidak',
                style: TextStyle(
                  color: Color.fromARGB(255, 135, 129, 129),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
              ),
              child: const Text(
                'Ya',
                style: TextStyle(
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
        (route) => false,
      );
    }
  }

  // =====================================================
  // HAPUS POSTINGAN
  // =====================================================

  Future<void> _confirmDeletePost(
    String postId,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Postingan'),
          content: const Text(
            'Apakah Anda yakin ingin menghapus postingan ini?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text(
                'Tidak',
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
              ),
              child: const Text(
                'Ya',
                style: TextStyle(
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (result != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Postingan berhasil dihapus.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal menghapus postingan.',
          ),
        ),
      );
    }
  }

  // =====================================================
  // KONVERSI MEDIA LIST
  // =====================================================

  List<Map<String, dynamic>> _convertMediaList(
    dynamic value,
  ) {
    if (value == null) {
      return [];
    }

    if (value is! List) {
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
  // VALIDASI URL
  // =====================================================

  bool _isValidUrl(
    String url,
  ) {
    final uri = Uri.tryParse(url);

    return uri != null &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  // =====================================================
  // THUMBNAIL VIDEO CLOUDINARY
  // =====================================================

  String _getVideoThumbnailUrl(
    String videoUrl,
  ) {
    if (videoUrl.contains(
      '/video/upload/',
    )) {
      String thumbnailUrl = videoUrl.replaceFirst(
        '/video/upload/',
        '/video/upload/so_0/',
      );

      thumbnailUrl = thumbnailUrl.replaceFirst(
        RegExp(
          r'\.(mp4|mov|avi|mkv|webm)(\?.*)?$',
          caseSensitive: false,
        ),
        '.jpg',
      );

      return thumbnailUrl;
    }

    return videoUrl;
  }

  // =====================================================
  // BUILD PROFILE
  // =====================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Silakan login terlebih dahulu.',
          ),
        ),
      );
    }

    return StreamBuilder<
        DocumentSnapshot<
            Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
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
                'Gagal memuat data profil.',
              ),
            ),
          );
        }

        final userData =
            userSnapshot.data?.data() ?? {};

        final firstName =
            userData['firstName'] ?? '';

        final lastName =
            userData['lastName'] ?? '';

        final fullName =
            '$firstName $lastName'.trim();

        final email =
            userData['email'] ??
                user.email ??
                '-';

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
              elevation: 0,
              automaticallyImplyLeading: false,

              leading: IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.black,
                ),
              ),

              actions: [
                IconButton(
                  onPressed: _confirmLogout,
                  icon: const Icon(
                    Icons.logout,
                    color: Colors.black,
                  ),
                ),
              ],
            ),

            body: NestedScrollView(
              headerSliverBuilder: (
                context,
                innerBoxIsScrolled,
              ) {
                return [
                  // =====================================================
                  // HEADER PROFILE
                  // =====================================================

                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        const SizedBox(
                          height: 10,
                        ),

                        CircleAvatar(
                          radius: 40,
                          backgroundImage:
                              profileImageUrl
                                      .toString()
                                      .isNotEmpty
                                  ? NetworkImage(
                                      profileImageUrl,
                                    )
                                  : const AssetImage(
                                      'assets/images/profile.jpg',
                                    ) as ImageProvider,
                        ),

                        const SizedBox(
                          height: 10,
                        ),

                        Text(
                          fullName.isEmpty
                              ? 'Pengguna CodeShare'
                              : fullName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(
                          height: 4,
                        ),

                        Text(
                          email,
                          style: const TextStyle(
                            color: Colors.grey,
                          ),
                        ),

                        const SizedBox(
                          height: 4,
                        ),

                        Text(
                          bio,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.grey,
                          ),
                        ),

                        const SizedBox(
                          height: 20,
                        ),

                        StreamBuilder<
                            QuerySnapshot<
                                Map<String,
                                    dynamic>>>(
                          stream: FirebaseFirestore
                              .instance
                              .collection('posts')
                              .where(
                                'userId',
                                isEqualTo: user.uid,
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

                        SizedBox(
                          width: 170,
                          height: 45,
                          child: ElevatedButton(
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const EditProfilePage(),
                                ),
                              );
                            },
                            style:
                                ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color(0xFF4F46E5),
                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(
                                  12,
                                ),
                              ),
                            ),
                            child: const Text(
                              'Edit Profile',
                              style: TextStyle(
                                color: Colors.white,
                              ),
                            ),
                          ),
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
                    delegate: _TabBarDelegate(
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
                            text: 'Photos & Videos',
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
                    user.uid,
                    profileImageUrl,
                  ),
                  _buildMediaTab(
                    user.uid,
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
    String userId,
    String profileImageUrl,
  ) {
    return StreamBuilder<
        QuerySnapshot<
            Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .where(
            'userId',
            isEqualTo: userId,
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

        final sortedPosts = [...posts];

        sortedPosts.sort((a, b) {
          final aTime =
              a.data()['createdAt'];

          final bTime =
              b.data()['createdAt'];

          if (aTime == null &&
              bTime == null) {
            return 0;
          }

          if (aTime == null) {
            return 1;
          }

          if (bTime == null) {
            return -1;
          }

          return (bTime as Timestamp)
              .compareTo(
            aTime as Timestamp,
          );
        });

        if (sortedPosts.isEmpty) {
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
          itemCount: sortedPosts.length,
          itemBuilder: (
            context,
            index,
          ) {
            final postDocument =
                sortedPosts[index];

            return _buildPostCard(
              postDocument.id,
              postDocument.data(),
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
    String postId,
    Map<String, dynamic> post,
    String profileImageUrl,
  ) {
    final authorName =
        post['authorName'] ??
            'Pengguna CodeShare';

    final description =
        post['description'] ?? '';

    final category =
        post['category'] ?? 'Umum';

    final mediaList =
        _convertMediaList(
      post['mediaList'],
    );

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              // FOTO PROFIL YANG SAMA DENGAN HEADER PROFILE
              CircleAvatar(
                radius: 20,
                backgroundImage:
                    profileImageUrl
                            .toString()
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

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      authorName,
                      style: const TextStyle(
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),

                    const SizedBox(
                      height: 3,
                    ),

                    Text(
                      category,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              IconButton(
                onPressed: () {
                  _confirmDeletePost(
                    postId,
                  );
                },
                icon: const Icon(
                  Icons.more_vert,
                  color: Colors.black,
                ),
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
              description,
              style: const TextStyle(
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
    List<Map<String, dynamic>> mediaList,
  ) {
    if (mediaList.isEmpty) {
      return const SizedBox();
    }

    return Column(
      children: [
        SizedBox(
          height: 400,
          child: PageView.builder(
            itemCount: mediaList.length,
            itemBuilder: (
              context,
              index,
            ) {
              final media =
                  mediaList[index];

              final String mediaUrl =
                  media['mediaUrl']
                          ?.toString() ??
                      '';

              final String mediaType =
                  media['mediaType']
                          ?.toString() ??
                      'image';

              if (!_isValidUrl(
                mediaUrl,
              )) {
                return const Center(
                  child: Text(
                    'Media tidak valid.',
                  ),
                );
              }

              if (mediaType == 'video') {
                return VideoPostWidget(
                  videoUrl: mediaUrl,
                );
              }

              // FOTO TIDAK DIPOTONG
              // DAN TETAP MENGGUNAKAN RASIO ASLINYA
              return Center(
                child: Image.network(
                  mediaUrl,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (
                    context,
                    error,
                    stackTrace,
                  ) {
                    return const Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: Colors.grey,
                        size: 45,
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // =====================================================
  // PHOTOS & VIDEOS TAB
  // =====================================================

  Widget _buildMediaTab(
    String userId,
  ) {
    return StreamBuilder<
        QuerySnapshot<
            Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .where(
            'userId',
            isEqualTo: userId,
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
              'Gagal memuat media.',
            ),
          );
        }

        final posts =
            snapshot.data?.docs ?? [];

        final sortedPosts = [...posts];

        sortedPosts.sort((a, b) {
          final aTime =
              a.data()['createdAt'];

          final bTime =
              b.data()['createdAt'];

          if (aTime == null &&
              bTime == null) {
            return 0;
          }

          if (aTime == null) {
            return 1;
          }

          if (bTime == null) {
            return -1;
          }

          return (bTime as Timestamp)
              .compareTo(
            aTime as Timestamp,
          );
        });

        final List<
                Map<String, dynamic>>
            allMedia = [];

        for (final postDocument
            in sortedPosts) {
          final post =
              postDocument.data();

          final mediaList =
              _convertMediaList(
            post['mediaList'],
          );

          for (final media
              in mediaList) {
            allMedia.add({
              'postId':
                  postDocument.id,
              'post':
                  post,
              'mediaUrl':
                  media['mediaUrl'] ?? '',
              'mediaType':
                  media['mediaType'] ?? 'image',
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
          ),
          itemCount: allMedia.length,
          itemBuilder: (
            context,
            index,
          ) {
            final media =
                allMedia[index];

            final postId =
                media['postId'];

            final String mediaUrl =
                media['mediaUrl']
                        ?.toString() ??
                    '';

            final String mediaType =
                media['mediaType']
                        ?.toString() ??
                    'image';

            return Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  onTap: () {
                    _showPostDetail(
                      media['post'],
                    );
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (mediaType ==
                              'image' &&
                          _isValidUrl(
                            mediaUrl,
                          ))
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
                                    .broken_image_outlined,
                                color:
                                    Colors.grey,
                              ),
                            );
                          },
                        )
                      else if (mediaType ==
                              'video' &&
                          _isValidUrl(
                            mediaUrl,
                          ))
                        Image.network(
                          _getVideoThumbnailUrl(
                            mediaUrl,
                          ),
                          fit: BoxFit.cover,
                          loadingBuilder: (
                            context,
                            child,
                            loadingProgress,
                          ) {
                            if (loadingProgress ==
                                null) {
                              return child;
                            }

                            return Container(
                              color:
                                  Colors.black,
                              child:
                                  const Center(
                                child:
                                    CircularProgressIndicator(
                                  color: Colors
                                      .white,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (
                            context,
                            error,
                            stackTrace,
                          ) {
                            return Container(
                              color:
                                  Colors.black,
                              child:
                                  const Center(
                                child:
                                    Icon(
                                  Icons
                                      .video_library,
                                  color: Colors
                                      .white,
                                  size: 45,
                                ),
                              ),
                            );
                          },
                        )
                      else
                        Container(
                          color: Colors
                              .grey
                              .shade300,
                          child:
                              const Icon(
                            Icons
                                .broken_image_outlined,
                            color:
                                Colors.grey,
                          ),
                        ),

                      if (mediaType ==
                          'video')
                        const Center(
                          child: Icon(
                            Icons
                                .play_circle_fill,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),

                      if (mediaType ==
                          'video')
                        const Positioned(
                          right: 5,
                          bottom: 5,
                          child: Icon(
                            Icons.videocam,
                            color: Colors.white,
                          ),
                        ),
                    ],
                  ),
                ),

                Positioned(
                  top: 2,
                  right: 2,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                    ),
                    onPressed: () {
                      _confirmDeletePost(
                        postId,
                      );
                    },
                    icon: const Icon(
                      Icons.more_vert,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ],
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
  ) {
    final description =
        post['description'] ?? '';

    final category =
        post['category'] ?? 'Umum';

    final mediaList =
        _convertMediaList(
      post['mediaList'],
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          maxChildSize: 0.95,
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
                      const CircleAvatar(
                        child: Icon(
                          Icons.person,
                        ),
                      ),

                      const SizedBox(
                        width: 10,
                      ),

                      Text(
                        post['authorName'] ??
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
                      const EdgeInsets.symmetric(
                    horizontal: 15,
                  ),
                  child: Text(
                    category,
                    style: const TextStyle(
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
                      description,
                      style:
                          const TextStyle(
                        fontSize: 16,
                      ),
                    ),
                  ),

                SizedBox(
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

                      final String mediaUrl =
                          media['mediaUrl']
                                  ?.toString() ??
                              '';

                      final String mediaType =
                          media['mediaType']
                                  ?.toString() ??
                              'image';

                      if (mediaType ==
                          'video') {
                        return VideoPostWidget(
                          videoUrl: mediaUrl,
                        );
                      }

                      return Center(
                        child:
                            Image.network(
                          mediaUrl,
                          fit: BoxFit.contain,
                          width:
                              double.infinity,
                        ),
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

class _TabBarDelegate
    extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _TabBarDelegate(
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
    covariant _TabBarDelegate
        oldDelegate,
  ) {
    return false;
  }
}

// =====================================================
// VIDEO PLAYER
// =====================================================

class VideoPostWidget
    extends StatefulWidget {
  final String videoUrl;

  const VideoPostWidget({
    super.key,
    required this.videoUrl,
  });

  @override
  State<VideoPostWidget> createState() =>
      _VideoPostWidgetState();
}

class _VideoPostWidgetState
    extends State<VideoPostWidget> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();

    _initializeVideo();
  }

  Future<void> _initializeVideo()
      async {
    final controller =
        VideoPlayerController.networkUrl(
      Uri.parse(
        widget.videoUrl,
      ),
    );

    _controller = controller;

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
        !controller.value.isInitialized) {
      return;
    }

    if (controller.value.isPlaying) {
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
        !controller.value.isInitialized) {
      return const Center(
        child:
            CircularProgressIndicator(),
      );
    }

    final aspectRatio =
        controller.value.aspectRatio;

    return Center(
      child: AspectRatio(
        aspectRatio:
            aspectRatio > 0
                ? aspectRatio
                : 16 / 9,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(
              controller,
            ),

            IconButton(
              onPressed:
                  _toggleVideo,
              icon: Icon(
                controller.value.isPlaying
                    ? Icons
                        .pause_circle_filled
                    : Icons
                        .play_circle_filled,
                color: Colors.white,
                size: 60,
              ),
            ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child:
                  VideoProgressIndicator(
                controller,
                allowScrubbing: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}