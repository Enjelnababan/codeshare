
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'user_profile.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController searchController =
      TextEditingController();

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final List<String> categories = [
    'All',
    'Programming',
    'Mobile Development',
    'Web Development',
    'Database',
    'UI/UX Design',
    'Technology News',
  ];

  int selectedCategory = 0;

  final List<String> searchHistory = [];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  bool _isValidUrl(String url) {
    final uri = Uri.tryParse(url);

    return uri != null &&
        (uri.scheme == 'http' ||
            uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  List<Map<String, dynamic>> _convertMediaList(
    dynamic value,
  ) {
    if (value == null || value is! List) {
      return [];
    }

    return value
        .whereType<Map>()
        .map(
          (item) => Map<String, dynamic>.from(item),
        )
        .toList();
  }

  void _saveSearchHistory(String keyword) {
    final searchText = keyword.trim();

    if (searchText.isEmpty) return;

    setState(() {
      searchHistory.remove(searchText);
      searchHistory.insert(0, searchText);
    });
  }

  void _removeSearchHistory(String keyword) {
    setState(() {
      searchHistory.remove(keyword);
    });
  }

  void _clearSearchHistory() {
    setState(() {
      searchHistory.clear();
    });
  }

  String _getCloudinaryVideoThumbnail(
    String videoUrl,
  ) {
    if (videoUrl.isEmpty) {
      return '';
    }

    if (videoUrl.contains('/video/upload/')) {
      return videoUrl
          .replaceFirst(
            '/video/upload/',
            '/video/upload/so_0,w_800,c_fill/',
          )
          .replaceFirst(
            RegExp(
              r'\.(mp4|mov|avi|mkv|webm)$',
              caseSensitive: false,
            ),
            '.jpg',
          );
    }

    return videoUrl;
  }

  void _openPostDetail(
    Map<String, dynamic> post,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            SearchPostDetailPage(
          post: post,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyword =
        searchController.text.trim();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: searchController,
                onSubmitted: (value) {
                  _saveSearchHistory(value);
                },
                onChanged: (value) {
                  setState(() {});
                },
                decoration: InputDecoration(
                  hintText:
                      'Cari postingan atau pengguna...',
                  prefixIcon: const Icon(
                    Icons.search,
                  ),
                  suffixIcon:
                      searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                setState(() {
                                  searchController
                                      .clear();
                                });
                              },
                              icon: const Icon(
                                Icons.close,
                              ),
                            )
                          : null,
                  filled: true,
                  fillColor:
                      Colors.grey.shade200,
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(30),
                    borderSide:
                        BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 15),

              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection:
                      Axis.horizontal,
                  itemCount:
                      categories.length,
                  itemBuilder:
                      (context, index) {
                    final selected =
                        selectedCategory == index;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedCategory =
                              index;
                        });
                      },
                      child: Container(
                        margin:
                            const EdgeInsets.only(
                          right: 10,
                        ),
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        decoration:
                            BoxDecoration(
                          color: selected
                              ? Colors.blue
                              : Colors.grey
                                  .shade200,
                          borderRadius:
                              BorderRadius.circular(
                            20,
                          ),
                        ),
                        child: Text(
                          categories[index],
                          style: TextStyle(
                            color: selected
                                ? Colors.white
                                : Colors.black,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 20),

              Expanded(
                child: keyword.isEmpty &&
                        selectedCategory == 0
                    ? _buildSearchHistory()
                    : _buildSearchResults(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchHistory() {
    if (searchHistory.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search,
              size: 60,
              color: Colors.grey,
            ),
            SizedBox(height: 10),
            Text(
              'Belum ada riwayat pencarian.',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Riwayat Pencarian',
              style: TextStyle(
                fontSize: 17,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed:
                  _clearSearchHistory,
              child: const Text(
                'Hapus Semua',
                style: TextStyle(
                  color: Colors.red,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 5),

        Expanded(
          child: ListView.builder(
            itemCount:
                searchHistory.length,
            itemBuilder:
                (context, index) {
              final history =
                  searchHistory[index];

              return ListTile(
                contentPadding:
                    EdgeInsets.zero,
                leading: const Icon(
                  Icons.history,
                  color: Colors.grey,
                ),
                title: Text(history),
                trailing: IconButton(
                  onPressed: () {
                    _removeSearchHistory(
                      history,
                    );
                  },
                  icon: const Icon(
                    Icons.close,
                    color: Colors.grey,
                  ),
                ),
                onTap: () {
                  setState(() {
                    searchController.text =
                        history;
                  });
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResults() {
    return StreamBuilder<
        QuerySnapshot<
            Map<String, dynamic>>>(
      stream: _firestore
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
              'Gagal memuat hasil pencarian.',
            ),
          );
        }

        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child:
                CircularProgressIndicator(),
          );
        }

        if (!snapshot.hasData ||
            snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada postingan.',
            ),
          );
        }

        final keyword =
            searchController.text
                .trim()
                .toLowerCase();

        final selectedCategoryName =
            categories[selectedCategory]
                .toLowerCase();

        final filteredPosts =
            snapshot.data!.docs.where(
          (document) {
            final post =
                document.data();

            final description =
                (post['description'] ??
                        '')
                    .toString()
                    .toLowerCase();

            final authorName =
                (post['authorName'] ??
                        '')
                    .toString()
                    .toLowerCase();

            final category =
                (post['category'] ??
                        '')
                    .toString()
                    .toLowerCase();

            final categoryMatch =
                selectedCategoryName ==
                        'all' ||
                    category ==
                        selectedCategoryName;

            final searchMatch =
                description.contains(
                      keyword,
                    ) ||
                    authorName.contains(
                      keyword,
                    ) ||
                    category.contains(
                      keyword,
                    );

            return categoryMatch &&
                searchMatch;
          },
        ).toList();

        if (filteredPosts.isEmpty) {
          return const Center(
            child: Text(
              'Tidak ditemukan postingan.',
            ),
          );
        }

        final List<
                Map<String, dynamic>>
            allMedia = [];

        for (final document
            in filteredPosts) {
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
                  media['mediaUrl'] ?? '',
              'mediaType':
                  media['mediaType'] ??
                      'image',
            });
          }
        }

        if (allMedia.isEmpty) {
          return const Center(
            child: Text(
              'Tidak ada foto atau video.',
            ),
          );
        }

        return GridView.builder(
          padding:
              const EdgeInsets.only(
            bottom: 20,
          ),
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 2,
            mainAxisSpacing: 2,
            childAspectRatio: 0.75,
          ),
          itemCount:
              allMedia.length,
          itemBuilder:
              (context, index) {
            final media =
                allMedia[index];

            final post =
                media['post']
                    as Map<String, dynamic>;

            final mediaUrl =
                media['mediaUrl']
                    .toString();

            final mediaType =
                media['mediaType']
                    .toString();

            return GestureDetector(
              onTap: () {
                _openPostDetail(post);
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (mediaType == 'image' &&
                      _isValidUrl(mediaUrl))
                    Image.network(
                      mediaUrl,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (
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
                      _getCloudinaryVideoThumbnail(
                        mediaUrl,
                      ),
                      fit: BoxFit.cover,
                      errorBuilder:
                          (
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
                                .video_library,
                            color:
                                Colors.grey,
                            size: 40,
                          ),
                        );
                      },
                    )
                  else
                    Container(
                      color:
                          Colors.grey.shade300,
                      child: const Icon(
                        Icons
                            .broken_image_outlined,
                        color: Colors.grey,
                      ),
                    ),

                  if (mediaType == 'video')
                    const Center(
                      child: Icon(
                        Icons
                            .play_circle_fill,
                        color: Colors.white,
                        size: 45,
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
}

class SearchPostDetailPage
extends StatelessWidget {
final Map<String, dynamic> post;

const SearchPostDetailPage({
super.key,
required this.post,
});

List<Map<String, dynamic>>
_convertMediaList(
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

void _openUserProfile(
BuildContext context,
) {
final userId =
post['userId']?.toString() ?? '';


if (userId.isEmpty) {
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

final userId =
    post['userId']?.toString() ?? '';

return Scaffold(
  backgroundColor:
      Colors.white,

  appBar: AppBar(
    backgroundColor:
        Colors.white,

    surfaceTintColor:
        Colors.white,

    elevation: 0,

    leading:
        IconButton(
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

    title: const Text(
      'Postingan',

      style: TextStyle(
        color: Colors.black,
        fontWeight:
            FontWeight.bold,
      ),
    ),
  ),

  body:
      SingleChildScrollView(
    child: Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        if (userId.isNotEmpty)
          StreamBuilder<
              DocumentSnapshot<
                  Map<String, dynamic>>>(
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

              final profileImageUrl =
                  userData[
                              'profileImageUrl']
                          ?.toString() ??
                      '';

              final firstName =
                  userData['firstName']
                          ?.toString() ??
                      '';

              final lastName =
                  userData['lastName']
                          ?.toString() ??
                      '';

              final fullName =
                  '$firstName $lastName'
                      .trim();

              final displayName =
                  fullName.isNotEmpty
                      ? fullName
                      : authorName
                          .toString();

              return Padding(
                padding:
                    const EdgeInsets.all(
                  15,
                ),

                child:
                    GestureDetector(
                  onTap: () {
                    _openUserProfile(
                      context,
                    );
                  },

                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,

                        backgroundImage:
                            profileImageUrl
                                    .isNotEmpty
                                ? NetworkImage(
                                    profileImageUrl,
                                  )
                                : null,

                        child:
                            profileImageUrl
                                    .isEmpty
                                ? const Icon(
                                    Icons
                                        .person,
                                  )
                                : null,
                      ),

                      const SizedBox(
                        width: 10,
                      ),

                      Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,

                        children: [
                          Text(
                            displayName,

                            style:
                                const TextStyle(
                              fontWeight:
                                  FontWeight
                                      .bold,

                              fontSize: 17,
                            ),
                          ),

                          const SizedBox(
                            height: 3,
                          ),

                          Text(
                            category
                                .toString(),

                            style:
                                const TextStyle(
                              color:
                                  Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          )
        else
          Padding(
            padding:
                const EdgeInsets.all(
              15,
            ),

            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,

                  child: Icon(
                    Icons.person,
                  ),
                ),

                const SizedBox(
                  width: 10,
                ),

                Text(
                  authorName.toString(),

                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.bold,

                    fontSize: 17,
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
                const EdgeInsets
                    .symmetric(
              horizontal: 15,
            ),

            child: Text(
              description.toString(),

              style:
                  const TextStyle(
                fontSize: 16,
              ),
            ),
          ),

        const SizedBox(
          height: 15,
        ),

        if (mediaList.isNotEmpty)
          SizedBox(
            height: 450,

            child:
                PageView.builder(
              itemCount:
                  mediaList.length,

              itemBuilder:
                  (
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

                if (!_isValidUrl(
                  mediaUrl,
                )) {
                  return const Center(
                    child: Text(
                      'Media tidak valid.',
                    ),
                  );
                }

                if (mediaType ==
                    'video') {
                  return SearchVideoPlayer(
                    videoUrl:
                        mediaUrl,
                  );
                }

                return InteractiveViewer(
                  child:
                      Image.network(
                    mediaUrl,

                    width:
                        double.infinity,

                    fit: BoxFit.contain,

                    errorBuilder:
                        (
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


class SearchVideoPlayer
    extends StatefulWidget {
  final String videoUrl;

  const SearchVideoPlayer({
    super.key,
    required this.videoUrl,
  });

  @override
  State<SearchVideoPlayer>
      createState() =>
          _SearchVideoPlayerState();
}

class _SearchVideoPlayerState
    extends State<SearchVideoPlayer> {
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
      await controller
          .initialize();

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

