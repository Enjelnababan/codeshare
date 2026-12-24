import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChangeEmailPage extends StatefulWidget {
  const ChangeEmailPage({super.key});

  @override
  State<ChangeEmailPage> createState() => _ChangeEmailPageState();
}

class _ChangeEmailPageState extends State<ChangeEmailPage> {
  final _formKey = GlobalKey<FormState>();

  final _newEmailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _hidePassword = true;
  String? _pendingEmail;

  @override
  void dispose() {
    _newEmailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _sendVerificationToNewEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null || user.email == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      if (_newEmailController.text.trim() == user.email) {
        _showMessage('Email baru harus berbeda dari email lama.');
        return;
      }

      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: _passwordController.text,
      );

      await user.reauthenticateWithCredential(credential);

      await FirebaseAuth.instance.setLanguageCode('id');

      await user.verifyBeforeUpdateEmail(
        _newEmailController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _pendingEmail = _newEmailController.text.trim();
      });

      _showMessage(
        'Tautan verifikasi telah dikirim ke $_pendingEmail.',
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Gagal mengirim tautan verifikasi.';

      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = 'Password tidak sesuai.';
      } else if (e.code == 'email-already-in-use') {
        message = 'Email tersebut sudah digunakan akun lain.';
      } else if (e.code == 'invalid-email') {
        message = 'Format email tidak valid.';
      } else if (e.code == 'network-request-failed') {
        message = 'Tidak ada koneksi internet.';
      }

      _showMessage(message);
    } catch (e) {
      _showMessage('Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _checkEmailVerification() async {
    if (_pendingEmail == null) {
      _showMessage('Kirim tautan verifikasi terlebih dahulu.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      await user.reload();

      final refreshedUser = FirebaseAuth.instance.currentUser;

      if (refreshedUser?.email != _pendingEmail) {
        _showMessage(
          'Email baru belum terverifikasi. Silakan buka tautan di email baru.',
        );
        return;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(refreshedUser!.uid)
          .set(
        {
          'email': refreshedUser.email,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Email Berhasil Diubah'),
            content: const Text(
              'Silakan login kembali menggunakan email baru.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
        (route) => false,
      );
    } on FirebaseException catch (e) {
      _showMessage(e.message ?? 'Gagal memeriksa email baru.');
    } catch (e) {
      _showMessage('Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email baru wajib diisi';
    }

    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value.trim())) {
      return 'Masukkan alamat email yang valid';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final currentEmail = FirebaseAuth.instance.currentUser?.email ?? '-';

    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Email')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Email saat ini: $currentEmail'),
                const SizedBox(height: 25),

                TextFormField(
                  controller: _newEmailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                  decoration: InputDecoration(
                    hintText: 'Email Baru',
                    prefixIcon: const Icon(Icons.email),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                TextFormField(
                  controller: _passwordController,
                  obscureText: _hidePassword,
                  validator: _validatePassword,
                  decoration: InputDecoration(
                    hintText: 'Password Saat Ini',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() => _hidePassword = !_hidePassword);
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                const Text(
                  'Tautan verifikasi akan dikirim ke email baru.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed:
                        _isLoading ? null : _sendVerificationToNewEmail,
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('KIRIM TAUTAN VERIFIKASI'),
                  ),
                ),

                if (_pendingEmail != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : _checkEmailVerification,
                      child: const Text('SAYA SUDAH VERIFIKASI'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}