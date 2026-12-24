import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:codeshare/screens/change_password.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:codeshare/screens/change_email.dart';
import 'package:image_picker/image_picker.dart';

import 'package:codeshare/screens/cloudinary_service.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() =>
      _EditProfilePageState();
}

class _EditProfilePageState
    extends State<EditProfilePage> {
  String _name = '';
  String _bio = '';
  String _email = '';
  String _profileImageUrl = '';

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // =====================================================
  // LOAD PROFILE
  // =====================================================

  Future<void> _loadProfile() async {
    try {
      final user =
          FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (mounted) {
          _showMessage(
            'Silakan login terlebih dahulu.',
          );
        }
        return;
      }

      final document =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

      final data =
          document.data() ?? {};

      final firstName =
          data['firstName']?.toString() ?? '';

      final lastName =
          data['lastName']?.toString() ?? '';

      if (!mounted) return;

      setState(() {
        _name =
            '$firstName $lastName'.trim();

        _bio =
            data['bio']?.toString() ?? '';

        _email =
            user.email ??
                data['email']?.toString() ??
                '';

        _profileImageUrl =
            data['profileImageUrl']
                    ?.toString() ??
                '';
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;

      _showMessage(
        e.message ??
            'Gagal memuat profil.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal memuat profil: $e',
      );
    } finally {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    }
  }

  // =====================================================
  // CHANGE PHOTO
  // =====================================================

  Future<void> _changePhoto() async {
    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'Silakan login terlebih dahulu.',
      );
      return;
    }

    try {
      final ImagePicker imagePicker =
          ImagePicker();

      final XFile? selectedImage =
          await imagePicker.pickImage(
        source: ImageSource.gallery,
      );

      if (selectedImage == null) {
        return;
      }

      if (!mounted) return;

      setState(() {
        _isUploadingPhoto = true;
      });

      final File imageFile =
          File(selectedImage.path);

      final String imageUrl =
          await CloudinaryService.uploadMedia(
        imageFile,
        false,
      );

      if (imageUrl.trim().isEmpty) {
        throw Exception(
          'URL foto dari Cloudinary kosong.',
        );
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(
        {
          'profileImageUrl':
              imageUrl.trim(),

          'updatedAt':
              FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (!mounted) return;

      setState(() {
        _profileImageUrl =
            imageUrl.trim();

        _isUploadingPhoto = false;
      });

      _showMessage(
        'Foto profil berhasil diperbarui.',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isUploadingPhoto = false;
      });

      _showMessage(
        'Gagal mengubah foto profil: $e',
      );
    }
  }

  // =====================================================
  // EDIT NAME
  // =====================================================

  Future<void> _editName() async {
    final String? result =
        await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return EditTextDialog(
          title: 'Edit Name',
          initialValue: _name,
          maxLines: 1,
        );
      },
    );

    if (!mounted) return;

    if (result != null) {
      setState(() {
        _name = result;
      });
    }
  }

  // =====================================================
  // EDIT BIO
  // =====================================================

  Future<void> _editBio() async {
    final String? result =
        await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return EditTextDialog(
          title: 'Edit Bio',
          initialValue: _bio,
          maxLines: 3,
        );
      },
    );

    if (!mounted) return;

    if (result != null) {
      setState(() {
        _bio = result;
      });
    }
  }

  // =====================================================
  // SAVE PROFILE
  // =====================================================

  Future<void> _saveProfile() async {
    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'Silakan login terlebih dahulu.',
      );
      return;
    }

    if (_name.trim().isEmpty) {
      _showMessage(
        'Nama tidak boleh kosong.',
      );
      return;
    }

    if (!mounted) return;

    setState(() {
      _isSaving = true;
    });

    bool saveSuccess = false;

    try {
      final nameParts =
          _name.trim().split(
                RegExp(r'\s+'),
              );

      final firstName =
          nameParts.first;

      final lastName =
          nameParts.length > 1
              ? nameParts
                  .sublist(1)
                  .join(' ')
              : '';

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(
        {
          'uid': user.uid,

          'firstName':
              firstName,

          'lastName':
              lastName,

          'email':
              user.email,

          'bio':
              _bio.trim(),

          'updatedAt':
              FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      saveSuccess = true;
    } on FirebaseException catch (e) {
      if (!mounted) return;

      _showMessage(
        e.message ??
            'Gagal menyimpan perubahan.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal menyimpan profil: $e',
      );
    }

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    if (saveSuccess && mounted) {
      _showMessage(
        'Profil berhasil diperbarui.',
      );

      await Future.delayed(
        const Duration(
          milliseconds: 500,
        ),
      );

      if (!mounted) return;

      Navigator.pop(context);
    }
  }

  // =====================================================
  // SHOW MESSAGE
  // =====================================================

  void _showMessage(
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
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child:
              CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor:
          Colors.white,

      appBar: AppBar(
        backgroundColor:
            Colors.white,

        elevation: 0,

        centerTitle: true,

        title: const Text(
          'Edit Profile',

          style: TextStyle(
            color: Colors.black,
            fontWeight:
                FontWeight.bold,
          ),
        ),

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: Colors.black,
          ),

          onPressed:
              _isSaving ||
                      _isUploadingPhoto
                  ? null
                  : () {
                      Navigator.pop(
                        context,
                      );
                    },
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: 
          ScrollViewKeyboardDismissBehavior.onDrag,
          
          child: Padding(
            padding: const EdgeInsets.symmetric(
            horizontal: 20,
          ),

          child: Column(
            children: [
              const SizedBox(
                height: 30,
              ),

              // =====================================================
              // FOTO PROFIL
              // =====================================================

              _isUploadingPhoto
                  ? const CircleAvatar(
                      radius: 40,

                      child:
                          CircularProgressIndicator(),
                    )
                  : CircleAvatar(
                      radius: 40,

                      backgroundImage:
                          _profileImageUrl
                                  .isNotEmpty
                              ? NetworkImage(
                                  _profileImageUrl,
                                )
                              : const AssetImage(
                                  'assets/images/profile.jpg',
                                ),
                    ),

              const SizedBox(
                height: 10,
              ),

              GestureDetector(
                onTap:
                    _isSaving ||
                            _isUploadingPhoto
                        ? null
                        : _changePhoto,

                child: const Text(
                  'Change Photo',

                  style: TextStyle(
                    color: Colors.blue,
                    fontSize: 16,
                  ),
                ),
              ),

              const SizedBox(
                height: 40,
              ),

              // =====================================================
              // NAME
              // =====================================================

              _buildItem(
                title: 'Name',

                value: _name.isEmpty
                    ? 'Tambahkan nama'
                    : _name,

                onTap: _editName,
              ),

              // =====================================================
              // BIO
              // =====================================================

              _buildItem(
                title: 'Bio',

                value: _bio.isEmpty
                    ? 'Tambahkan bio'
                    : _bio,

                onTap: _editBio,
              ),

              // =====================================================
              // EMAIL
              // =====================================================

              _buildItem(
                title: 'Email',

                value: _email,

                onTap: () {
                  Navigator.push(
                    context,

                    MaterialPageRoute(
                      builder:
                          (context) =>
                              const ChangeEmailPage(),
                    ),
                  ).then(
                    (_) {
                      if (mounted) {
                        _loadProfile();
                      }
                    },
                  );
                },
              ),

              // =====================================================
              // PASSWORD
              // =====================================================

              _buildItem(
                title: 'Password',

                value:
                    'Ubah password',

                onTap: () {
                  Navigator.push(
                    context,

                    MaterialPageRoute(
                      builder:
                          (context) =>
                              const ChangePasswordPage(),
                    ),
                  );
                },
              ),

              const SizedBox(
                height: 30,
              ),

              // =====================================================
              // SAVE BUTTON
              // =====================================================

              SizedBox(
                width:
                    double.infinity,

                height: 55,

                child:
                    ElevatedButton(
                  onPressed:
                      _isSaving ||
                              _isUploadingPhoto
                          ? null
                          : _saveProfile,

                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color(
                      0xFF4F46E5,
                    ),

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        30,
                      ),
                    ),
                  ),

                  child: _isSaving
                      ? const SizedBox(
                          width: 24,
                          height: 24,

                          child:
                              CircularProgressIndicator(
                            color:
                                Colors.white,
                            strokeWidth:
                                2,
                          ),
                        )
                      : const Text(
                          'Simpan Perubahan',

                          style:
                              TextStyle(
                            color:
                                Colors.white,

                            fontSize:
                                18,

                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                ),
              ),

              const SizedBox(
                height: 30,
              ),
            ],
          ),
        ),
      ),
    )
    );
  }

  // =====================================================
  // PROFILE ITEM
  // =====================================================

  Widget _buildItem({
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap:
          _isSaving ||
                  _isUploadingPhoto
              ? null
              : onTap,

      child: Padding(
        padding:
            const EdgeInsets.symmetric(
          vertical: 18,
        ),

        child: Row(
          children: [
            Expanded(
              child: Text(
                title,

                style:
                    const TextStyle(
                  fontSize: 18,
                ),
              ),
            ),

            Flexible(
              child: Text(
                value,

                maxLines: 1,

                overflow:
                    TextOverflow.ellipsis,

                style:
                    const TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              ),
            ),

            const SizedBox(
              width: 8,
            ),

            const Icon(
              Icons.chevron_right,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// DIALOG EDIT TEXT
// =====================================================

class EditTextDialog
    extends StatefulWidget {
  final String title;
  final String initialValue;
  final int maxLines;

  const EditTextDialog({
    super.key,
    required this.title,
    required this.initialValue,
    required this.maxLines,
  });

  @override
  State<EditTextDialog> createState() =>
      _EditTextDialogState();
}

class _EditTextDialogState
    extends State<EditTextDialog> {
  late final TextEditingController
      _controller;

  @override
  void initState() {
    super.initState();

    _controller =
        TextEditingController(
      text: widget.initialValue,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return AlertDialog(
      title: Text(
        widget.title,
      ),

      content: TextField(
        controller: _controller,

        autofocus: true,

        maxLines:
            widget.maxLines,

        decoration:
            InputDecoration(
          hintText:
              'Masukkan ${widget.title}',
        ),
      ),

      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(
              context,
            );
          },

          child: const Text(
            'Batal',
          ),
        ),

        ElevatedButton(
          onPressed: () {
            Navigator.pop(
              context,
              _controller.text.trim(),
            );
          },

          child: const Text(
            'Simpan',
          ),
        ),
      ],
    );
  }
}