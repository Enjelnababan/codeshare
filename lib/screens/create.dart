import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:codeshare/screens/cloudinary_service.dart';

class CreatePostPage extends StatefulWidget {
  final List<XFile> files;

  const CreatePostPage({
    super.key,
    required this.files,
  });

  @override
  State<CreatePostPage> createState() =>
      _CreatePostPageState();
}

class _CreatePostPageState
    extends State<CreatePostPage> {
  final TextEditingController
      descriptionController =
      TextEditingController();

  String? selectedCategory;

  bool isLoading = false;

  final List<String> categories = [
    'Programming',
    'Mobile Development',
    'Web Development',
    'Database',
    'UI/UX Design',
    'Technology News',
  ];

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  // =====================================================
  // CEK FILE VIDEO
  // =====================================================

  bool _isVideoFile(
    XFile file,
  ) {
    final String mimeType =
        file.mimeType?.toLowerCase() ?? '';

    if (mimeType.startsWith('video/')) {
      return true;
    }

    final String fileName =
        file.name.toLowerCase();

    return fileName.endsWith('.mp4') ||
        fileName.endsWith('.mov') ||
        fileName.endsWith('.avi') ||
        fileName.endsWith('.mkv') ||
        fileName.endsWith('.webm') ||
        fileName.endsWith('.3gp') ||
        fileName.endsWith('.m4v');
  }

  // =====================================================
  // CREATE POST
  // =====================================================

  Future<void> createPost() async {
    if (descriptionController.text
        .trim()
        .isEmpty) {
      showMessage(
        'Silakan masukkan deskripsi postingan.',
      );
      return;
    }

    if (selectedCategory == null) {
      showMessage(
        'Silakan pilih kategori.',
      );
      return;
    }

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage(
        'Silakan login terlebih dahulu.',
      );
      return;
    }

    if (widget.files.isEmpty) {
      showMessage(
        'Silakan pilih foto atau video terlebih dahulu.',
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // =====================================================
      // 1. MENGAMBIL DATA USER
      // =====================================================

      final userSnapshot =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

      final Map<String, dynamic> userData =
          userSnapshot.data() ?? {};

      final String firstName =
          userData['firstName']
                  ?.toString() ??
              '';

      final String lastName =
          userData['lastName']
                  ?.toString() ??
              '';

      final String fullName =
          '$firstName $lastName'.trim();

      final String authorName =
          fullName.isEmpty
              ? user.email ?? 'User'
              : fullName;

      // =====================================================
      // 2. UPLOAD SEMUA MEDIA
      // =====================================================

      final List<Map<String, dynamic>>
          mediaList = [];

      for (final XFile selectedFile
          in widget.files) {
        final File mediaFile =
            File(selectedFile.path);

        if (!await mediaFile.exists()) {
          continue;
        }

        final bool isVideo =
            _isVideoFile(selectedFile);

        debugPrint(
          'FILE PATH: ${selectedFile.path}',
        );

        debugPrint(
          'FILE NAME: ${selectedFile.name}',
        );

        debugPrint(
          'MIME TYPE: ${selectedFile.mimeType}',
        );

        debugPrint(
          'IS VIDEO: $isVideo',
        );

        final String mediaUrl =
            await CloudinaryService.uploadMedia(
          mediaFile,
          isVideo,
        );

        if (mediaUrl.trim().isEmpty) {
          continue;
        }

        mediaList.add({
          'mediaUrl':
              mediaUrl.trim(),

          'mediaType':
              isVideo
                  ? 'video'
                  : 'image',
        });
      }

      // =====================================================
      // 3. CEK HASIL UPLOAD
      // =====================================================

      if (mediaList.isEmpty) {
        showMessage(
          'Tidak ada media yang berhasil diupload.',
        );
        return;
      }

      // =====================================================
      // 4. SIMPAN POSTINGAN KE FIRESTORE
      // =====================================================

      await FirebaseFirestore.instance
          .collection('posts')
          .add({
        'userId':
            user.uid,

        'authorName':
            authorName,

        'description':
            descriptionController.text
                .trim(),

        'category':
            selectedCategory,

        'mediaList':
            mediaList,

        'likes':
            <String>[],

        'bookmarks':
            <String>[],

        'commentCount':
            0,

        'createdAt':
            FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Postingan berhasil dibuat.',
          ),
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      debugPrint(
        'ERROR CREATE POST: $error',
      );

      if (!mounted) return;

      showMessage(
        'Gagal membuat postingan: $error',
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // =====================================================
  // SHOW MESSAGE
  // =====================================================

  void showMessage(
    String message,
  ) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFFFF7F7),

      appBar: AppBar(
        backgroundColor:
            Colors.white,

        elevation: 0,

        centerTitle: true,

        leading: IconButton(
          onPressed: isLoading
              ? null
              : () {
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
          'Buat Postingan',

          style: TextStyle(
            color: Colors.black,

            fontWeight:
                FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.all(20),

          child: Column(
            children: [
              // =====================================================
              // PREVIEW SEMUA MEDIA
              // =====================================================

              SizedBox(
                height: 220,

                child: ListView.builder(
                  scrollDirection:
                      Axis.horizontal,

                  itemCount:
                      widget.files.length,

                  itemBuilder:
                      (
                    context,
                    index,
                  ) {
                    final XFile file =
                        widget.files[index];

                    final bool isVideo =
                        _isVideoFile(file);

                    return Container(
                      width: 220,

                      margin:
                          const EdgeInsets.only(
                        right: 10,
                      ),

                      decoration:
                          BoxDecoration(
                        borderRadius:
                            BorderRadius
                                .circular(
                          12,
                        ),

                        color:
                            Colors.black,
                      ),

                      clipBehavior:
                          Clip.antiAlias,

                      child: isVideo
                          ? const Center(
                              child:
                                  Icon(
                                Icons
                                    .play_circle_fill,

                                color:
                                    Colors.white,

                                size:
                                    60,
                              ),
                            )
                          : Image.file(
                              File(
                                file.path,
                              ),

                              fit:
                                  BoxFit.cover,

                              errorBuilder:
                                  (
                                context,
                                error,
                                stackTrace,
                              ) {
                                return const Center(
                                  child:
                                      Icon(
                                    Icons
                                        .broken_image,

                                    color:
                                        Colors.white,

                                    size:
                                        50,
                                  ),
                                );
                              },
                            ),
                    );
                  },
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              // =====================================================
              // DESKRIPSI
              // =====================================================

              TextField(
                controller:
                    descriptionController,

                enabled:
                    !isLoading,

                maxLines:
                    5,

                decoration:
                    const InputDecoration(
                  hintText:
                      'Deskripsi postingan',

                  border:
                      UnderlineInputBorder(),
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              // =====================================================
              // KATEGORI
              // =====================================================

              DropdownButtonFormField<
                  String>(
                value:
                    selectedCategory,

                decoration:
                    const InputDecoration(
                  labelText:
                      'Kategori',

                  border:
                      UnderlineInputBorder(),
                ),

                items:
                    categories.map(
                  (
                    category,
                  ) {
                    return DropdownMenuItem<
                        String>(
                      value:
                          category,

                      child:
                          Text(
                        category,
                      ),
                    );
                  },
                ).toList(),

                onChanged:
                    isLoading
                        ? null
                        : (
                            value,
                          ) {
                            setState(
                              () {
                                selectedCategory =
                                    value;
                              },
                            );
                          },
              ),

              const SizedBox(
                height: 30,
              ),

              // =====================================================
              // TOMBOL POSTING
              // =====================================================

              SizedBox(
                width:
                    double.infinity,

                height:
                    50,

                child:
                    ElevatedButton(
                  onPressed:
                      isLoading
                          ? null
                          : createPost,

                  style:
                      ElevatedButton
                          .styleFrom(
                    backgroundColor:
                        Colors.green,

                    foregroundColor:
                        Colors.white,

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius
                              .circular(
                        25,
                      ),
                    ),
                  ),

                  child:
                      isLoading
                          ? const SizedBox(
                              width:
                                  24,

                              height:
                                  24,

                              child:
                                  CircularProgressIndicator(
                                color:
                                    Colors.white,

                                strokeWidth:
                                    2,
                              ),
                            )
                          : const Text(
                              'Posting',

                              style:
                                  TextStyle(
                                fontSize:
                                    16,

                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}