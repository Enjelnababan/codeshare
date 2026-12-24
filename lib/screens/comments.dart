import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CommentModel {
  final String id;
  final String userId;
  final String username;
  final String text;
  final String avatarUrl;
  final List<CommentModel> replies;

  CommentModel({
    required this.id,
    required this.userId,
    required this.username,
    required this.text,
    required this.avatarUrl,
    this.replies = const [],
  });

  factory CommentModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};

    return CommentModel(
      id: document.id,
      userId: data['userId'] ?? '',
      username: data['username'] ?? 'Pengguna',
      text: data['text'] ?? '',
      avatarUrl: data['avatarUrl'] ?? '',
    );
  }
}

class CommentsPage extends StatefulWidget {
  final String postId;
  final String postOwnerId;

  const CommentsPage({
    super.key,
    required this.postId,
    required this.postOwnerId,
  });

  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  final TextEditingController _commentController =
      TextEditingController();

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  // =====================================================
  // REFERENSI KOMENTAR
  // =====================================================

  CollectionReference<Map<String, dynamic>>
      get _commentsReference {
    return _firestore
        .collection('posts')
        .doc(widget.postId)
        .collection('comments');
  }

  // =====================================================
  // MENGAMBIL DATA USER
  // =====================================================

  Future<Map<String, dynamic>> _getCurrentUserData() async {
    final user = _auth.currentUser;

    if (user == null) {
      return {};
    }

    final userDocument = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();

    return userDocument.data() ?? {};
  }

  // =====================================================
  // MENAMBAHKAN KOMENTAR
  // =====================================================

  Future<void> _sendComment() async {
  final text = _commentController.text.trim();

  if (text.isEmpty) {
    return;
  }

  final user = _auth.currentUser;

  if (user == null) {
    return;
  }

  try {
    final userData = await _getCurrentUserData();

    final firstName =
        userData['firstName'] ?? '';

    final lastName =
        userData['lastName'] ?? '';

    final username =
        '$firstName $lastName'.trim();

    final finalUsername =
        username.isEmpty
            ? user.email ?? 'Pengguna'
            : username;

    final avatarUrl =
        userData['profileImageUrl'] ??
        userData['profileImage'] ??
        userData['avatarUrl'] ??
        '';

    final postReference = _firestore
        .collection('posts')
        .doc(widget.postId);

    final commentReference =
        postReference
            .collection('comments')
            .doc();

    // =====================================================
    // TRANSACTION
    // =====================================================

    await _firestore.runTransaction(
      (transaction) async {
        final postSnapshot =
            await transaction.get(postReference);

        if (!postSnapshot.exists) {
          throw Exception(
            'Postingan tidak ditemukan',
          );
        }

        final postData =
            postSnapshot.data() ??
            {};

        final currentCommentCount =
            postData['commentCount'] ?? 0;

        transaction.set(
          commentReference,
          {
            'userId': user.uid,
            'username': finalUsername,
            'text': text,
            'avatarUrl': avatarUrl,
            'createdAt':
                FieldValue.serverTimestamp(),
          },
        );

        transaction.update(
          postReference,
          {
            'commentCount':
                currentCommentCount + 1,
          },
        );
      },
    );

    _commentController.clear();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Komentar berhasil ditambahkan.',
        ),
      ),
    );
  } catch (e) {
    debugPrint(
      'ERROR MENAMBAH KOMENTAR: $e',
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Gagal menambahkan komentar: $e',
        ),
      ),
    );
  }
}

  // =====================================================
  // MEMBALAS KOMENTAR
  // =====================================================

  Future<void> _replyToComment(
    String commentId,
  ) async {
    final replyController =
        TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(
              context,
            ).viewInsets.bottom,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller:
                        replyController,
                    autofocus: true,
                    textInputAction:
                        TextInputAction.send,
                    decoration:
                        InputDecoration(
                      hintText:
                          'Balas komentar...',
                      filled: true,
                      fillColor:
                          Colors.grey.shade100,
                      border:
                          OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(
                          25,
                        ),
                        borderSide:
                            BorderSide.none,
                      ),
                    ),
                  ),
                ),

                IconButton(
                  onPressed: () async {
                    final text =
                        replyController
                            .text
                            .trim();

                    if (text.isEmpty) {
                      return;
                    }

                    final user =
                        _auth.currentUser;

                    if (user == null) {
                      return;
                    }

                    try {
                      final userData =
                          await _getCurrentUserData();

                      final firstName =
                          userData[
                                  'firstName'] ??
                              '';

                      final lastName =
                          userData[
                                  'lastName'] ??
                              '';

                      final username =
                          '$firstName $lastName'
                              .trim();

                      final finalUsername =
                          username.isEmpty
                              ? user.email ??
                                  'Pengguna'
                              : username;

                      final avatarUrl =
                          userData[
                                  'profileImageUrl'] ??
                              userData[
                                  'profileImage'] ??
                              userData[
                                  'avatarUrl'] ??
                              '';

                      await _commentsReference
                          .doc(commentId)
                          .collection('replies')
                          .add({
                        'userId':
                            user.uid,
                        'username':
                            finalUsername,
                        'text': text,
                        'avatarUrl':
                            avatarUrl,
                        'createdAt':
                            FieldValue
                                .serverTimestamp(),
                      });

                      replyController.clear();

                      if (context.mounted) {
                        Navigator.pop(
                          context,
                        );
                      }
                    } catch (e) {
                      if (!context.mounted) {
                        return;
                      }

                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Gagal membalas komentar.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(
                    Icons.send,
                    color:
                        Color(0xFF73007A),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    replyController.dispose();
  }

  // =====================================================
  // BADGE PEMBUAT POSTINGAN
  // =====================================================

  Widget _buildCreatorBadge() {
    return Container(
      width: 18,
      height: 18,
      decoration: const BoxDecoration(
        color: Color(0xFF73007A),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.star,
        color: Colors.white,
        size: 11,
      ),
    );
  }

  // =====================================================
  // TAMPILAN REPLY
  // =====================================================

  Widget _buildReply(
    DocumentSnapshot<Map<String, dynamic>>
        replyDocument,
  ) {
    final reply =
        replyDocument.data() ?? {};

    final userId =
        reply['userId'] ?? '';

    final username =
        reply['username'] ?? 'Pengguna';

    final text =
        reply['text'] ?? '';

    final avatarUrl =
        reply['avatarUrl'] ?? '';

    final isCreator =
        userId == widget.postOwnerId;

    return Padding(
      padding: const EdgeInsets.only(
        left: 55,
        right: 16,
        top: 8,
        bottom: 8,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundImage:
                avatarUrl.isNotEmpty
                    ? NetworkImage(
                        avatarUrl,
                      )
                    : null,
            child: avatarUrl.isEmpty
                ? const Icon(
                    Icons.person,
                    size: 18,
                  )
                : null,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        username,
                        style:
                            const TextStyle(
                          fontWeight:
                              FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),

                    if (isCreator) ...[
                      const SizedBox(width: 5),
                      _buildCreatorBadge(),
                    ],
                  ],
                ),

                const SizedBox(height: 4),

                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // TAMPILAN KOMENTAR
  // =====================================================

  Widget _buildComment(
    DocumentSnapshot<Map<String, dynamic>>
        commentDocument,
  ) {
    final comment =
        commentDocument.data() ?? {};

    final commentId =
        commentDocument.id;

    final userId =
        comment['userId'] ?? '';

    final username =
        comment['username'] ?? 'Pengguna';

    final text =
        comment['text'] ?? '';

    final avatarUrl =
        comment['avatarUrl'] ?? '';

    final isCreator =
        userId == widget.postOwnerId;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundImage:
                avatarUrl.isNotEmpty
                    ? NetworkImage(
                        avatarUrl,
                      )
                    : null,
            child: avatarUrl.isEmpty
                ? const Icon(
                    Icons.person,
                  )
                : null,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        username,
                        style:
                            const TextStyle(
                          fontWeight:
                              FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),

                    if (isCreator) ...[
                      const SizedBox(width: 5),
                      _buildCreatorBadge(),
                    ],
                  ],
                ),

                const SizedBox(height: 4),

                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 6),

                GestureDetector(
                  onTap: () {
                    _replyToComment(
                      commentId,
                    );
                  },
                  child: const Text(
                    'Balas',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ),

                StreamBuilder<
                    QuerySnapshot<
                        Map<String,
                            dynamic>>>(
                  stream: _commentsReference
                      .doc(commentId)
                      .collection('replies')
                      .orderBy(
                        'createdAt',
                        descending: false,
                      )
                      .snapshots(),
                  builder: (
                    context,
                    snapshot,
                  ) {
                    if (!snapshot.hasData ||
                        snapshot
                            .data!
                            .docs
                            .isEmpty) {
                      return const SizedBox();
                    }

                    final replies =
                        snapshot.data!.docs;

                    return Column(
                      children: replies
                          .map(
                            (reply) =>
                                _buildReply(
                              reply,
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // BUILD HALAMAN KOMENTAR
  // =====================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Komentar',
        ),
        centerTitle: true,
      ),

      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<
                    Map<String, dynamic>>>(
              stream: _commentsReference
                  .orderBy(
                    'createdAt',
                    descending: false,
                  )
                  .snapshots(),
              builder: (
                context,
                snapshot,
              ) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Gagal memuat komentar.',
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
                      'Belum ada komentar',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 15,
                      ),
                    ),
                  );
                }

                final comments =
                    snapshot.data!.docs;

                return ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(
                    vertical: 10,
                  ),
                  itemCount:
                      comments.length,
                  itemBuilder: (
                    context,
                    index,
                  ) {
                    return _buildComment(
                      comments[index],
                    );
                  },
                );
              },
            ),
          ),

          // =================================================
          // INPUT KOMENTAR
          // =================================================

          SafeArea(
            top: false,
            child: Container(
              padding:
                  const EdgeInsets.fromLTRB(
                16,
                10,
                16,
                10,
              ),
              decoration:
                  BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withOpacity(0.1),
                    blurRadius: 5,
                    offset:
                        const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller:
                          _commentController,
                      textInputAction:
                          TextInputAction.send,
                      onSubmitted: (_) =>
                          _sendComment(),
                      decoration:
                          InputDecoration(
                        hintText:
                            'Tulis komentar...',
                        filled: true,
                        fillColor:
                            Colors.grey.shade100,
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(
                            25,
                          ),
                          borderSide:
                              BorderSide.none,
                        ),
                      ),
                    ),
                  ),

                  IconButton(
                    onPressed:
                        _sendComment,
                    icon: const Icon(
                      Icons.send,
                      color:
                          Color(0xFF73007A),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}