import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'user_profile.dart';

class BookmarkPage extends StatefulWidget {
  const BookmarkPage({
    super.key,
  });

  @override
  State<BookmarkPage> createState() =>
      _BookmarkPageState();
}

class _BookmarkPageState
    extends State<BookmarkPage> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  // ======================================================
  // HAPUS BOOKMARK
  // ======================================================

  Future<void> _removeBookmark(
    String postId,
  ) async {
    final user =
        _auth.currentUser;

    if (user == null) return;

    try {
      await _firestore
          .collection('posts')
          .doc(postId)
          .update({
        'bookmarks': FieldValue.arrayRemove([
          user.uid,
        ]),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Postingan dihapus dari bookmark.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal menghapus bookmark.',
          ),
        ),
      );
    }
  }

  // ======================================================
  // KONVERSI MEDIA LIST
  // ======================================================

  List<Map<String, dynamic>> _convertMediaList(
    dynamic value,
  ) {
    if (value == null ||
        value is! List) {
      return [];
    }

    return value
        .whereType<Map>()
        .map(
          (item) =>
              Map<String, dynamic>.from(
            item,
          ),
        )
        .toList();
  }

  // ======================================================
  // VALIDASI URL
  // ======================================================

  bool _isValidUrl(
    String url,
  ) {
    final uri =
        Uri.tryParse(url);

    return uri != null &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  // ======================================================
  // THUMBNAIL VIDEO CLOUDINARY
  // ======================================================

  String _getVideoThumbnailUrl(
    String videoUrl,
  ) {
    if (videoUrl.contains(
      '/video/upload/',
    )) {
      String thumbnailUrl =
          videoUrl.replaceFirst(
        '/video/upload/',
        '/video/upload/so_0/',
      );

      thumbnailUrl =
          thumbnailUrl.replaceFirst(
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

  // ======================================================
  // BUKA DETAIL POSTINGAN
  // ======================================================

  void _openPostDetail(
    Map<String, dynamic> post,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            BookmarkPostDetailPage(
          post: post,
        ),
      ),
    );
  }

  // ======================================================
  // BUILD
  // ======================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final user =
        _auth.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Text(
            'Silakan login terlebih dahulu.',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(
                top: 15,
                bottom: 5,
              ),
              child: Text(
                'Bookmark',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight:
                      FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),

            Align(
              alignment:
                  Alignment.centerLeft,
              child: IconButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                  );
                },
                icon: const Icon(
                  Icons
                      .arrow_back_ios_new,
                  color: Colors.black,
                ),
              ),
            ),

            Expanded(
              child: StreamBuilder<
                  QuerySnapshot<
                      Map<String,
                          dynamic>>>(
                stream: _firestore
                    .collection('posts')
                    .where(
                      'bookmarks',
                      arrayContains:
                          user.uid,
                    )
                    .snapshots(),

                builder: (
                  context,
                  snapshot,
                ) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Gagal memuat bookmark.',
                      ),
                    );
                  }

                  if (snapshot
                          .connectionState ==
                      ConnectionState
                          .waiting) {
                    return const Center(
                      child:
                          CircularProgressIndicator(),
                    );
                  }

                  if (!snapshot.hasData ||
                      snapshot
                          .data!
                          .docs
                          .isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisSize:
                            MainAxisSize.min,
                        children: [
                          Icon(
                            Icons
                                .bookmark_border_rounded,
                            size: 70,
                            color: Colors.grey,
                          ),
                          SizedBox(
                            height: 12,
                          ),
                          Text(
                            'Belum ada bookmark',
                            style:
                                TextStyle(
                              fontWeight:
                                  FontWeight
                                      .bold,
                              fontSize: 17,
                            ),
                          ),
                          SizedBox(
                            height: 5,
                          ),
                          Text(
                            'Simpan postingan yang ingin kamu lihat lagi.',
                            textAlign:
                                TextAlign
                                    .center,
                            style:
                                TextStyle(
                              color:
                                  Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final posts =
                      snapshot.data!.docs
                          .toList();

                  posts.sort(
                    (a, b) {
                      final aData =
                          a.data();

                      final bData =
                          b.data();

                      final aBookmarkTimes =
                          aData[
                                  'bookmarkTimes']
                              as Map<
                                  String,
                                  dynamic>?;

                      final bBookmarkTimes =
                          bData[
                                  'bookmarkTimes']
                              as Map<
                                  String,
                                  dynamic>?;

                      final aTime =
                          aBookmarkTimes?[
                              user.uid];

                      final bTime =
                          bBookmarkTimes?[
                              user.uid];

                      if (aTime
                              is Timestamp &&
                          bTime
                              is Timestamp) {
                        return aTime
                            .compareTo(
                          bTime,
                        );
                      }

                      return 0;
                    },
                  );

                  return GridView.builder(
                    padding:
                        const EdgeInsets
                            .only(
                      top: 3,
                      bottom: 15,
                    ),

                    itemCount:
                        posts.length,

                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                      childAspectRatio:
                          0.62,
                    ),

                    itemBuilder: (
                      context,
                      index,
                    ) {
                      final postDocument =
                          posts[index];

                      final post =
                          postDocument.data();

                      final postId =
                          postDocument.id;

                      final mediaList =
                          _convertMediaList(
                        post[
                            'mediaList'],
                      );

                      if (mediaList
                          .isEmpty) {
                        return Container(
                          color: Colors
                              .grey
                              .shade300,
                          child:
                              const Icon(
                            Icons
                                .image_not_supported,
                            color:
                                Colors.grey,
                          ),
                        );
                      }

                      final firstMedia =
                          mediaList.first;

                      final String
                          mediaUrl =
                          firstMedia[
                                      'mediaUrl']
                                  ?.toString() ??
                              '';

                      final String
                          mediaType =
                          firstMedia[
                                      'mediaType']
                                  ?.toString() ??
                              'image';

                      final String
                          description =
                          post[
                                      'description']
                                  ?.toString() ??
                              '';

                      return GestureDetector(
                        onTap: () {
                          _openPostDetail(
                            post,
                          );
                        },

                        child: Stack(
                          fit: StackFit
                              .expand,

                          children: [
                            if (mediaType ==
                                    'image' &&
                                _isValidUrl(
                                  mediaUrl,
                                ))
                              Image.network(
                                mediaUrl,
                                fit: BoxFit
                                    .cover,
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
                                          .image_not_supported_outlined,
                                      size: 40,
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
                                fit: BoxFit
                                    .cover,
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
                                        color:
                                            Colors.white,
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
                                        color:
                                            Colors.white,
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
                                  size: 40,
                                  color:
                                      Colors.grey,
                                ),
                              ),

                            if (mediaType ==
                                    'video' &&
                                _isValidUrl(
                                  mediaUrl,
                                ))
                              const Center(
                                child: Icon(
                                  Icons
                                      .play_circle_fill,
                                  color:
                                      Colors.white,
                                  size: 48,
                                ),
                              ),

                            const Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 80,
                              child:
                                  DecoratedBox(
                                decoration:
                                    BoxDecoration(
                                  gradient:
                                      LinearGradient(
                                    colors: [
                                      Colors
                                          .transparent,
                                      Colors
                                          .black54,
                                    ],
                                    begin:
                                        Alignment
                                            .topCenter,
                                    end:
                                        Alignment
                                            .bottomCenter,
                                  ),
                                ),
                              ),
                            ),

                            Positioned(
                              left: 7,
                              right: 7,
                              bottom: 7,
                              child: Text(
                                description,
                                maxLines: 2,
                                overflow:
                                    TextOverflow
                                        .ellipsis,
                                style:
                                    const TextStyle(
                                  color:
                                      Colors.white,
                                  fontSize: 11,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                ),
                              ),
                            ),

                            Positioned(
                              top: 2,
                              right: 2,
                              child:
                                  IconButton(
                                onPressed: () {
                                  _removeBookmark(
                                    postId,
                                  );
                                },
                                icon:
                                    const Icon(
                                  Icons
                                      .bookmark,
                                  color:
                                      Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// DETAIL POSTINGAN BOOKMARK
// ======================================================

class BookmarkPostDetailPage
    extends StatelessWidget {
  final Map<String, dynamic> post;

  const BookmarkPostDetailPage({
    super.key,
    required this.post,
  });

  // ======================================================
  // KONVERSI MEDIA LIST
  // ======================================================

  List<Map<String, dynamic>> _convertMediaList(
    dynamic value,
  ) {
    if (value == null ||
        value is! List) {
      return [];
    }

    return value
        .whereType<Map>()
        .map(
          (item) =>
              Map<String, dynamic>.from(
            item,
          ),
        )
        .toList();
  }

  // ======================================================
  // VALIDASI URL
  // ======================================================

  bool _isValidUrl(
    String url,
  ) {
    final uri =
        Uri.tryParse(url);

    return uri != null &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  // ======================================================
  // BUKA PROFIL USER
  // ======================================================

  void _openUserProfile(
    BuildContext context,
    String userId,
  ) {
    if (userId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content: Text(
            'ID pengguna tidak ditemukan.',
          ),
        ),
      );

      return;
    }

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

  @override
  Widget build(
    BuildContext context,
  ) {
    final String userId =
        post['userId']
                ?.toString() ??
            '';

    final String description =
        post['description']
                ?.toString() ??
            '';

    final String category =
        post['category']
                ?.toString() ??
            'Umum';

    final mediaList =
        _convertMediaList(
      post['mediaList'],
    );

    return Scaffold(
      backgroundColor:
          Colors.white,

      appBar: AppBar(
        backgroundColor:
            Colors.white,

        surfaceTintColor:
            Colors.white,

        elevation: 0,

        leading: IconButton(
          onPressed: () {
            Navigator.pop(
              context,
            );
          },

          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black,
          ),
        ),

        title: const Text(
          'Postingan',

          style: TextStyle(
            color: Colors.black,
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            // ==================================================
            // DATA USER TERBARU
            // ==================================================

            StreamBuilder<
                DocumentSnapshot<
                    Map<String,
                        dynamic>>>(
              stream: FirebaseFirestore
                  .instance
                  .collection('users')
                  .doc(userId)
                  .snapshots(),

              builder: (
                context,
                userSnapshot,
              ) {
                final userData =
                    userSnapshot.data
                            ?.data() ??
                        {};

                final firstName =
                    userData[
                            'firstName']
                        ?.toString() ??
                    '';

                final lastName =
                    userData[
                            'lastName']
                        ?.toString() ??
                    '';

                final fullName =
                    '$firstName $lastName'
                        .trim();

                final authorName =
                    fullName.isNotEmpty
                        ? fullName
                        : post[
                                    'authorName']
                                ?.toString() ??
                            'Pengguna CodeShare';

                final profileImageUrl =
                    userData[
                            'profileImageUrl']
                        ?.toString() ??
                    '';

                return Padding(
                  padding:
                      const EdgeInsets
                          .all(
                    15,
                  ),

                  child:
                      GestureDetector(
                    onTap: () {
                      _openUserProfile(
                        context,
                        userId,
                      );
                    },

                    child: Row(
                      children: [
                        // FOTO PROFIL TERBARU
                        CircleAvatar(
                          radius: 24,

                          backgroundColor:
                              Colors
                                  .grey
                                  .shade300,

                          backgroundImage:
                              profileImageUrl
                                          .isNotEmpty &&
                                      _isValidUrl(
                                        profileImageUrl,
                                      )
                                  ? NetworkImage(
                                      profileImageUrl,
                                    )
                                  : null,

                          child: profileImageUrl
                                      .isEmpty ||
                                  !_isValidUrl(
                                    profileImageUrl,
                                  )
                              ? const Icon(
                                  Icons.person,
                                  color:
                                      Colors.white,
                                )
                              : null,
                        ),

                        const SizedBox(
                          width: 10,
                        ),

                        Text(
                          authorName,

                          style:
                              const TextStyle(
                            fontWeight:
                                FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // ==================================================
            // KATEGORI
            // ==================================================

            Padding(
              padding:
                  const EdgeInsets
                      .symmetric(
                horizontal: 15,
              ),

              child: Text(
                category,

                style:
                    const TextStyle(
                  color: Colors.grey,
                ),
              ),
            ),

            const SizedBox(
              height: 10,
            ),

            // ==================================================
            // DESKRIPSI
            // ==================================================

            if (description.isNotEmpty)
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

            // ==================================================
            // MEDIA
            // ==================================================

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

                  final String
                      mediaUrl =
                      media['mediaUrl']
                              ?.toString() ??
                          '';

                  final String
                      mediaType =
                      media['mediaType']
                              ?.toString() ??
                          'image';

                  if (!_isValidUrl(
                    mediaUrl,
                  )) {
                    return const Center(
                      child: Text(
                        'Media tidak dapat dibuka karena URL tidak valid.',
                        textAlign:
                            TextAlign.center,
                        style:
                            TextStyle(
                          color:
                              Colors.grey,
                        ),
                      ),
                    );
                  }

                  if (mediaType ==
                      'video') {
                    return BookmarkVideoPlayer(
                      videoUrl:
                          mediaUrl,
                    );
                  }

                  return InteractiveViewer(
                    child:
                        Image.network(
                      mediaUrl,
                      fit: BoxFit
                          .contain,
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
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// VIDEO PLAYER
// ======================================================

class BookmarkVideoPlayer
    extends StatefulWidget {
  final String videoUrl;

  const BookmarkVideoPlayer({
    super.key,
    required this.videoUrl,
  });

  @override
  State<BookmarkVideoPlayer>
      createState() =>
          _BookmarkVideoPlayerState();
}

class _BookmarkVideoPlayerState
    extends State<
        BookmarkVideoPlayer> {
  late VideoPlayerController
      _controller;

  @override
  void initState() {
    super.initState();

    _controller =
        VideoPlayerController
            .networkUrl(
      Uri.parse(
        widget.videoUrl,
      ),
    )..initialize().then((_) {
        if (mounted) {
          setState(() {});
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }

  void _toggleVideo() {
    if (!_controller
        .value
        .isInitialized) {
      return;
    }

    setState(() {
      if (_controller
          .value
          .isPlaying) {
        _controller.pause();
      } else {
        _controller.play();
      }
    });
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    if (!_controller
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
            onTap: _toggleVideo,

            child: Stack(
              alignment:
                  Alignment.center,

              children: [
                AspectRatio(
                  aspectRatio:
                      _controller
                          .value
                          .aspectRatio,

                  child: VideoPlayer(
                    _controller,
                  ),
                ),

                Icon(
                  _controller
                          .value
                          .isPlaying
                      ? Icons
                          .pause_circle_filled
                      : Icons
                          .play_circle_fill,

                  color: Colors.white,

                  size: 65,
                ),
              ],
            ),
          ),
        ),

        VideoProgressIndicator(
          _controller,

          allowScrubbing: true,
        ),
      ],
    );
  }
}