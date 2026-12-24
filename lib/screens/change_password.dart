import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();

  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _hideCurrentPassword = true;
  bool _hideNewPassword = true;
  bool _hideConfirmPassword = true;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null || user.email == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: _currentPasswordController.text,
      );

      await user.reauthenticateWithCredential(credential);

      await user.updatePassword(_newPasswordController.text);

      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Password Berhasil Diubah'),
            content: const Text(
              'Silakan login kembali menggunakan password baru.',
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
    } on FirebaseAuthException catch (e) {
      String message = 'Gagal mengubah password.';

      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = 'Password lama tidak sesuai.';
      } else if (e.code == 'weak-password') {
        message = 'Password baru terlalu lemah.';
      } else if (e.code == 'requires-recent-login') {
        message = 'Silakan login ulang, lalu coba kembali.';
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

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String? _validateRequired(String? value, String label) {
    if (value == null || value.isEmpty) {
      return '$label wajib diisi';
    }

    return null;
  }

  String? _validateNewPassword(String? value) {
    final requiredError = _validateRequired(value, 'Password baru');
    if (requiredError != null) return requiredError;

    if (value!.length < 6) {
      return 'Password minimal 6 karakter';
    }

    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value != _newPasswordController.text) {
      return 'Konfirmasi password tidak sama';
    }

    return null;
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String hintText,
    required bool isHidden,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isHidden,
      validator: validator,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: const Icon(Icons.lock),
        suffixIcon: IconButton(
          icon: Icon(
            isHidden ? Icons.visibility_off : Icons.visibility,
          ),
          onPressed: onToggle,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Password')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              children: [
                const Text(
                  'Masukkan password lama untuk keamanan, lalu buat password baru.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 30),

                _passwordField(
                  controller: _currentPasswordController,
                  hintText: 'Password Lama',
                  isHidden: _hideCurrentPassword,
                  onToggle: () {
                    setState(
                      () => _hideCurrentPassword = !_hideCurrentPassword,
                    );
                  },
                  validator: (value) =>
                      _validateRequired(value, 'Password lama'),
                ),
                const SizedBox(height: 15),

                _passwordField(
                  controller: _newPasswordController,
                  hintText: 'Password Baru',
                  isHidden: _hideNewPassword,
                  onToggle: () {
                    setState(() => _hideNewPassword = !_hideNewPassword);
                  },
                  validator: _validateNewPassword,
                ),
                const SizedBox(height: 15),

                _passwordField(
                  controller: _confirmPasswordController,
                  hintText: 'Konfirmasi Password Baru',
                  isHidden: _hideConfirmPassword,
                  onToggle: () {
                    setState(
                      () => _hideConfirmPassword = !_hideConfirmPassword,
                    );
                  },
                  validator: _validateConfirmPassword,
                ),
                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _changePassword,
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('UBAH PASSWORD'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}