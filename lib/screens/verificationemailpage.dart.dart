import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class VerificationEmailPage extends StatefulWidget {
  const VerificationEmailPage({super.key});

  @override
  State<VerificationEmailPage> createState() =>
      _VerificationEmailPageState();
}

class _VerificationEmailPageState extends State<VerificationEmailPage> {
  bool _isLoading = false;

  String get _email =>
      FirebaseAuth.instance.currentUser?.email ?? 'email Anda';

  Future<void> _resendVerificationEmail() async {
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        _showMessage('Sesi tidak ditemukan. Silakan daftar kembali.');
        return;
      }

      await FirebaseAuth.instance.setLanguageCode('id');
      await user.sendEmailVerification();

      _showMessage('Tautan verifikasi telah dikirim ulang ke $_email.');
    } on FirebaseAuthException catch (e) {
      _showMessage(e.message ?? 'Gagal mengirim ulang tautan.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _checkVerification() async {
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        _showMessage('Sesi tidak ditemukan. Silakan login kembali.');
        return;
      }

      await user.reload();

      final refreshedUser = FirebaseAuth.instance.currentUser;

      if (refreshedUser != null && refreshedUser.emailVerified) {
        await FirebaseAuth.instance.signOut();

        if (!mounted) return;

        _showMessage('Email berhasil diverifikasi. Silakan login.');

        Navigator.pushNamedAndRemoveUntil(
          context,
          '/login',
          (route) => false,
        );
      } else {
        _showMessage(
          'Email belum terverifikasi. Buka tautan yang dikirim ke email Anda.',
        );
      }
    } on FirebaseAuthException catch (e) {
      _showMessage(e.message ?? 'Gagal memeriksa status verifikasi.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _backToLogin() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      '/login',
      (route) => false,
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF73007A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF73007A),
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.mark_email_unread_outlined,
                    size: 75,
                    color: Color(0xFF73007A),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Verifikasi Email',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Tautan verifikasi telah dikirim ke:\n$_email',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Silakan cek Inbox atau folder Spam, lalu klik tautan '
                    'verifikasi. Setelah itu tekan tombol di bawah.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _checkVerification,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF73007A),
                        foregroundColor: Colors.white,
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                          : const Text('SAYA SUDAH VERIFIKASI'),
                    ),
                  ),
                  const SizedBox(height: 10),

                  TextButton(
                    onPressed:
                        _isLoading ? null : _resendVerificationEmail,
                    child: const Text('Kirim Ulang Tautan'),
                  ),

                  TextButton(
                    onPressed: _isLoading ? null : _backToLogin,
                    child: const Text('Kembali ke Login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}