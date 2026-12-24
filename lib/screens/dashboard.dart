import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

import 'bookmark.dart';
import 'profile.dart';
import 'report.dart';
import 'search.dart';
import 'create.dart';
import 'comments.dart';
import 'user_profile.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Future<void> _openGallery() async {
    try {
      final List<AssetEntity>? assets =
          await AssetPicker.pickAssets(
        context,
        pickerConfig: const AssetPickerConfig(
          maxAssets: 10,
          requestType: RequestType.common,
        ),
      );

      if (assets == null || assets.isEmpty || !mounted) {
        return;
      }

      final List<XFile> files = [];

      for (final AssetEntity asset in assets) {
        final File? file = await asset.file;

        if (file != null) {
          files.add(XFile(file.path));
        }
      }

      if (files.isEmpty || !mounted) {
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CreatePostPage(
            files: files,
          ),
        ),
      );
    } catch (e) {
      debugPrint('ERROR GALERI: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal membuka galeri: $e',
          ),
        ),
      );
    }
  }

  String _formatTime(dynamic value) {
    if (value is! Timestamp) {
      return 'Baru saja';
    }

    final date = value.toDate();
    final difference = DateTime.now().difference(date);

    if (difference.inMinutes < 1) {
      return 'Baru saja';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} menit';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} jam';
    }

    return '${difference.inDays} hari';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: buildDashboard(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        onTap: (index) {
          if (index == 0) {
            return;
          }

          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const SearchPage(),
              ),
            );
          }

          if (index == 2) {
            _openGallery();
          }

          if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const BookmarkPage(),
              ),
            );
          }

          if (index == 4) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfilePage(),
              ),
            );
          }
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_box_outlined),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_border),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: '',
          ),
        ],
      ),
    );
  }

  Widget buildDashboard() {
    return SafeArea(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 14,
            ),
            child: const Text(
              'CodeShare',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .orderBy(
                    'createdAt',
                    descending: true,
                  )
                  .snapshots(),
              builder: (
                context,
                snapshot,
              ) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Gagal memuat postingan.',
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: Text(
                      'Tidak ada data.',
                    ),
                  );
                }

                final posts = snapshot.data!.docs;

                if (posts.isEmpty) {
                  return const Center(
                    child: Text(
                      'Belum ada postingan.\n'
                      'Buat postingan pertama kamu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: posts.length,
                  itemBuilder: (
                    context,
                    index,
                  ) {
                    final postDocument = posts[index];

                    return _buildPostCard(
                      postDocument.id,
                      postDocument.data(),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostCard(
    String postId,
    Map<String, dynamic> post,
  ) {
    final description = post['description'] ?? '';
    final title = post['title'] ?? '';
    final category = post['category'] ?? 'Umum';

    final mediaList =
        post['mediaList'] as List<dynamic>? ?? [];

    final createdAt = post['createdAt'];

    final likes = List<String>.from(
      post['likes'] ?? [],
    );

    final bookmarks = List<String>.from(
      post['bookmarks'] ?? [],
    );

    final commentCount =
        (post['commentCount'] ?? 0).toInt();

    final currentUser =
        FirebaseAuth.instance.currentUser;

    final userId = currentUser?.uid;

    final isLiked =
        userId != null && likes.contains(userId);

    final isBookmarked =
        userId != null && bookmarks.contains(userId);

    final postOwnerId =
        post['userId']?.toString() ?? '';

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        if (postOwnerId.isNotEmpty)
          StreamBuilder<
              DocumentSnapshot<
                  Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(postOwnerId)
                .snapshots(),
            builder: (
              context,
              userSnapshot,
            ) {
              final userData =
                  userSnapshot.data?.data() ?? {};

              final firstName =
                  userData['firstName']
                          ?.toString() ??
                      '';

              final lastName =
                  userData['lastName']
                          ?.toString() ??
                      '';

              final fullName =
                  '$firstName $lastName'.trim();

              final authorName =
                  fullName.isNotEmpty
                      ? fullName
                      : post['authorName']
                              ?.toString() ??
                          'Pengguna CodeShare';

              final profileImageUrl =
                  userData['profileImageUrl']
                          ?.toString() ??
                      '';

              return Padding(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        _openUserProfile(
                          postOwnerId,
                        );
                      },
                      child: CircleAvatar(
                        radius: 20,
                        backgroundImage:
                            profileImageUrl
                                    .isNotEmpty
                                ? NetworkImage(
                                    profileImageUrl,
                                  )
                                : null,
                        child: profileImageUrl
                                .isEmpty
                            ? const Icon(
                                Icons.person,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          _openUserProfile(
                            postOwnerId,
                          );
                        },
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              authorName,
                              style:
                                  const TextStyle(
                                fontWeight:
                                    FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$category · '
                              '${_formatTime(createdAt)}',
                              style:
                                  const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        _showPostMenu(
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
              );
            },
          )
        else
          Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 20,
                  child: Icon(
                    Icons.person,
                  ),
                ),
                const SizedBox(width: 10),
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

        if (title.toString().isNotEmpty)
          Padding(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 15,
            ),
            child: Text(
              title,
              style:
                  const TextStyle(
                fontSize: 17,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ),

        if (description.toString().isNotEmpty)
          Padding(
            padding:
                const EdgeInsets.fromLTRB(
              15,
              8,
              15,
              15,
            ),
            child: Text(
              description,
              style:
                  const TextStyle(
                fontSize: 15,
              ),
            ),
          ),

        _buildMedia(mediaList),

        Padding(
          padding:
              const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 10,
          ),
          child: Text(
            '${likes.length} suka · '
            '$commentCount komentar',
            style:
                const TextStyle(
              color: Colors.grey,
            ),
          ),
        ),

        Row(
          children: [
            Expanded(
              child: TextButton.icon(
                onPressed: () {
                  _toggleLike(
                    postId,
                    isLiked,
                  );
                },
                icon: Icon(
                  isLiked
                      ? Icons.thumb_up
                      : Icons.thumb_up_alt_outlined,
                  color: isLiked
                      ? Colors.blue
                      : Colors.grey,
                ),
                label: Text(
                  'Suka',
                  style: TextStyle(
                    color: isLiked
                        ? Colors.blue
                        : Colors.grey,
                  ),
                ),
              ),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          CommentsPage(
                        postId: postId,
                        postOwnerId:
                            post['userId']
                                    ?.toString() ??
                                '',
                      ),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.mode_comment_outlined,
                  color: Colors.grey,
                ),
                label: const Text(
                  'Komentar',
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                ),
              ),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: () {
                  _toggleBookmark(
                    postId,
                    isBookmarked,
                  );
                },
                icon: Icon(
                  isBookmarked
                      ? Icons.bookmark
                      : Icons.bookmark_border,
                  color: isBookmarked
                      ? Colors.blue
                      : Colors.grey,
                ),
                label: Text(
                  'Simpan',
                  style: TextStyle(
                    color: isBookmarked
                        ? Colors.blue
                        : Colors.grey,
                  ),
                ),
              ),
            ),
          ],
        ),

        const Divider(height: 1),
      ],
    );
  }

  void _openUserProfile(
    String userId,
  ) {
    if (userId.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            OtherUserProfilePage(
          userId: userId,
        ),
      ),
    );
  }

  Widget _buildMedia(
    List<dynamic> mediaList,
  ) {
    if (mediaList.isEmpty) {
      return Container(
        width: double.infinity,
        height: 300,
        color: Colors.grey.shade300,
        child: const Center(
          child: Text(
            'Media tidak tersedia',
          ),
        ),
      );
    }

    return DynamicMediaPageView(
      mediaList: mediaList,
      onImageTap: _openImage,
    );
  }

  void _openImage(
    String imageUrl,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            FullImagePage(
          imageUrl: imageUrl,
        ),
      ),
    );
  }

  Future<void> _toggleLike(
    String postId,
    bool isLiked,
  ) async {
    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'Silakan login terlebih dahulu.',
      );
      return;
    }

    final postReference =
        FirebaseFirestore.instance
            .collection('posts')
            .doc(postId);

    try {
      if (isLiked) {
        await postReference.update({
          'likes':
              FieldValue.arrayRemove([
            user.uid,
          ]),
        });
      } else {
        await postReference.update({
          'likes':
              FieldValue.arrayUnion([
            user.uid,
          ]),
        });
      }
    } catch (e) {
      _showMessage(
        'Gagal mengubah suka.',
      );
    }
  }

  Future<void> _toggleBookmark(
    String postId,
    bool isBookmarked,
  ) async {
    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'Silakan login terlebih dahulu.',
      );
      return;
    }

    final postReference =
        FirebaseFirestore.instance
            .collection('posts')
            .doc(postId);

    try {
      if (isBookmarked) {
        await postReference.update({
          'bookmarks':
              FieldValue.arrayRemove([
            user.uid,
          ]),
        });

        _showMessage(
          'Postingan dihapus dari simpanan.',
        );
      } else {
        await postReference.update({
          'bookmarks':
              FieldValue.arrayUnion([
            user.uid,
          ]),
          'bookmarkTimes.${user.uid}':
              FieldValue.serverTimestamp(),
        });

        _showMessage(
          'Postingan berhasil disimpan.',
        );
      }
    } catch (e) {
      _showMessage(
        'Gagal menyimpan postingan.',
      );
    }
  }

  void _showPostMenu(
    String postId,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) {
        return SafeArea(
          child: ListTile(
            leading: const Icon(
              Icons.flag_outlined,
              color: Colors.blue,
            ),
            title: const Text(
              'Laporkan',
              style: TextStyle(
                color: Colors.blue,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
            onTap: () {
              Navigator.pop(context);

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ReportPostPage(
                    postId: postId,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// =====================================================
// DYNAMIC MEDIA PAGE VIEW
// =====================================================

class DynamicMediaPageView
    extends StatefulWidget {
  final List<dynamic> mediaList;

  final Function(String imageUrl)
      onImageTap;

  const DynamicMediaPageView({
    super.key,
    required this.mediaList,
    required this.onImageTap,
  });

  @override
  State<DynamicMediaPageView> createState() =>
      _DynamicMediaPageViewState();
}

class _DynamicMediaPageViewState
    extends State<DynamicMediaPageView> {
  late PageController _pageController;

  int _currentPage = 0;

  final Map<int, double> _aspectRatios = {};

  @override
  void initState() {
    super.initState();

    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();

    super.dispose();
  }

  void _updateAspectRatio(
    int index,
    double ratio,
  ) {
    if (ratio <= 0) return;

    if (_aspectRatios[index] == ratio) {
      return;
    }

    if (!mounted) return;

    setState(() {
      _aspectRatios[index] = ratio;
    });
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final screenWidth =
        MediaQuery.of(context).size.width;

    final currentRatio =
        _aspectRatios[_currentPage] ?? 1.0;

    final mediaHeight =
        screenWidth / currentRatio;

    return AnimatedSize(
      duration:
          const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      child: SizedBox(
        width: double.infinity,
        height: mediaHeight,
        child: PageView.builder(
          controller: _pageController,
          itemCount:
              widget.mediaList.length,
          onPageChanged: (index) {
            setState(() {
              _currentPage = index;
            });
          },
          itemBuilder: (
            context,
            index,
          ) {
            final media =
                Map<String, dynamic>.from(
              widget.mediaList[index],
            );

            final mediaType =
                media['mediaType']
                        ?.toString() ??
                    'image';

            final mediaUrl =
                media['mediaUrl']
                        ?.toString() ??
                    '';

            if (mediaUrl.isEmpty) {
              return const Center(
                child: Text(
                  'Media tidak tersedia',
                ),
              );
            }

            return MediaItem(
              key: ValueKey(mediaUrl),
              mediaType: mediaType,
              mediaUrl: mediaUrl,
              onAspectRatioChanged: (
                ratio,
              ) {
                _updateAspectRatio(
                  index,
                  ratio,
                );
              },
              onImageTap:
                  widget.onImageTap,
            );
          },
        ),
      ),
    );
  }
}

// =====================================================
// MEDIA ITEM
// =====================================================

class MediaItem
    extends StatefulWidget {
  final String mediaType;

  final String mediaUrl;

  final Function(double ratio)
      onAspectRatioChanged;

  final Function(String imageUrl)
      onImageTap;

  const MediaItem({
    super.key,
    required this.mediaType,
    required this.mediaUrl,
    required this.onAspectRatioChanged,
    required this.onImageTap,
  });

  @override
  State<MediaItem> createState() =>
      _MediaItemState();
}

class _MediaItemState
    extends State<MediaItem>
    with AutomaticKeepAliveClientMixin {
  bool _imageError = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();

    if (widget.mediaType == 'image') {
      _loadImageSize();
    }
  }

  void _loadImageSize() {
    final imageProvider =
        NetworkImage(widget.mediaUrl);

    final imageStream =
        imageProvider.resolve(
      const ImageConfiguration(),
    );

    late ImageStreamListener listener;

    listener = ImageStreamListener(
      (
        ImageInfo imageInfo,
        bool synchronousCall,
      ) {
        final imageWidth =
            imageInfo.image.width.toDouble();

        final imageHeight =
            imageInfo.image.height.toDouble();

        if (imageWidth > 0 &&
            imageHeight > 0) {
          widget.onAspectRatioChanged(
            imageWidth / imageHeight,
          );
        }

        imageStream.removeListener(
          listener,
        );
      },
      onError: (
        exception,
        stackTrace,
      ) {
        imageStream.removeListener(
          listener,
        );

        if (mounted) {
          setState(() {
            _imageError = true;
          });
        }
      },
    );

    imageStream.addListener(listener);
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    super.build(context);

    if (widget.mediaType == 'image') {
      return GestureDetector(
        onTap: () {
          widget.onImageTap(
            widget.mediaUrl,
          );
        },
        child: Image.network(
          widget.mediaUrl,
          width: double.infinity,
          height: double.infinity,

          // TIDAK MENGUBAH UKURAN ASLI
          fit: BoxFit.contain,

          errorBuilder: (
            context,
            error,
            stackTrace,
          ) {
            if (!_imageError) {
              return const SizedBox.shrink();
            }

            return const Center(
              child: Text(
                'Gagal memuat gambar',
              ),
            );
          },
        ),
      );
    }

    if (widget.mediaType == 'video') {
      return VideoPostWidget(
        key: ValueKey(widget.mediaUrl),
        videoUrl: widget.mediaUrl,
        onAspectRatioChanged:
            widget.onAspectRatioChanged,
      );
    }

    return const Center(
      child: Text(
        'Jenis media tidak didukung',
      ),
    );
  }
}

// =====================================================
// VIDEO PLAYER
// =====================================================

class VideoPostWidget
    extends StatefulWidget {
  final String videoUrl;

  final Function(double ratio)
      onAspectRatioChanged;

  const VideoPostWidget({
    super.key,
    required this.videoUrl,
    required this.onAspectRatioChanged,
  });

  @override
  State<VideoPostWidget> createState() =>
      _VideoPostWidgetState();
}

class _VideoPostWidgetState
    extends State<VideoPostWidget>
    with AutomaticKeepAliveClientMixin {
  late VideoPlayerController
      _controller;

  bool _isInitialized = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();

    _controller =
        VideoPlayerController.networkUrl(
      Uri.parse(
        widget.videoUrl,
      ),
    );

    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      await _controller.initialize();

      if (!mounted) return;

      final aspectRatio =
          _controller.value.aspectRatio;

      widget.onAspectRatioChanged(
        aspectRatio,
      );

      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      debugPrint(
        'Gagal memuat video: $e',
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }

  void _toggleVideo() {
    if (!_isInitialized) {
      return;
    }

    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
      } else {
        _controller.play();
      }
    });
  }

  void _rewindFiveSeconds() {
    if (!_isInitialized) {
      return;
    }

    final currentPosition =
        _controller.value.position;

    final newPosition =
        currentPosition -
            const Duration(
              seconds: 5,
            );

    _controller.seekTo(
      newPosition > Duration.zero
          ? newPosition
          : Duration.zero,
    );
  }

  void _forwardFiveSeconds() {
    if (!_isInitialized) {
      return;
    }

    final currentPosition =
        _controller.value.position;

    final duration =
        _controller.value.duration;

    final newPosition =
        currentPosition +
            const Duration(
              seconds: 5,
            );

    _controller.seekTo(
      newPosition < duration
          ? newPosition
          : duration,
    );
  }

  String _formatDuration(
    Duration duration,
  ) {
    String twoDigits(
      int number,
    ) {
      return number
          .toString()
          .padLeft(2, '0');
    }

    final minutes =
        duration.inMinutes.remainder(60);

    final seconds =
        duration.inSeconds.remainder(60);

    if (duration.inHours > 0) {
      return '${duration.inHours}:'
          '${twoDigits(minutes)}:'
          '${twoDigits(seconds)}';
    }

    return '${twoDigits(minutes)}:'
        '${twoDigits(seconds)}';
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    super.build(context);

    if (!_isInitialized) {
      return const SizedBox(
        width: double.infinity,
        height: 300,
      );
    }

    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: double.infinity,
                height: double.infinity,
                child: VideoPlayer(
                  _controller,
                ),
              ),

              Row(
                mainAxisAlignment:
                    MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed:
                        _rewindFiveSeconds,
                    icon: const Icon(
                      Icons.replay_5,
                      color: Colors.white,
                      size: 35,
                    ),
                  ),

                  const SizedBox(width: 20),

                  IconButton(
                    onPressed:
                        _toggleVideo,
                    icon: Icon(
                      _controller.value.isPlaying
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_filled,
                      color: Colors.white,
                      size: 55,
                    ),
                  ),

                  const SizedBox(width: 20),

                  IconButton(
                    onPressed:
                        _forwardFiveSeconds,
                    icon: const Icon(
                      Icons.forward_5,
                      color: Colors.white,
                      size: 35,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        SizedBox(
          height: 45,
          child: Row(
            children: [
              Padding(
                padding:
                    const EdgeInsets.only(
                  left: 8,
                ),
                child: Text(
                  _formatDuration(
                    _controller.value.position,
                  ),
                  style:
                      const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ),

              Expanded(
                child: VideoProgressIndicator(
                  _controller,
                  allowScrubbing: true,
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                ),
              ),

              Padding(
                padding:
                    const EdgeInsets.only(
                  right: 8,
                ),
                child: Text(
                  _formatDuration(
                    _controller.value.duration,
                  ),
                  style:
                      const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// =====================================================
// FULL IMAGE
// =====================================================

class FullImagePage
    extends StatelessWidget {
  final String imageUrl;

  const FullImagePage({
    super.key,
    required this.imageUrl,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme:
            const IconThemeData(
          color: Colors.white,
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}