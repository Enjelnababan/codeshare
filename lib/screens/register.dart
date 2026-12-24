import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    bool emailVerificationSent = false;

    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Akun gagal dibuat.');
      }

      // Mengirim tautan verifikasi ke email.
      await FirebaseAuth.instance.setLanguageCode('id');
      await user.sendEmailVerification();
      emailVerificationSent = true;

      // Menyimpan data profil. Password tidak pernah disimpan ke Firestore.
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'email': user.email,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      // User tetap login agar VerificationEmailPage dapat mengirim ulang tautan.
      Navigator.pushReplacementNamed(
        context,
        '/verify-email',
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Pendaftaran gagal. Silakan coba lagi.';

      if (e.code == 'email-already-in-use') {
        message =
            'Email tersebut sudah terdaftar. Silakan login atau gunakan email lain.';
      } else if (e.code == 'invalid-email') {
        message = 'Format email tidak valid.';
      } else if (e.code == 'weak-password') {
        message = 'Password terlalu lemah.';
      } else if (e.code == 'network-request-failed') {
        message = 'Tidak ada koneksi internet.';
      } else if (e.code == 'too-many-requests') {
        message = 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
      }

      _showMessage(message);
    } on FirebaseException catch (e) {
      if (emailVerificationSent) {
        _showMessage(
          'Tautan verifikasi sudah dikirim, tetapi profil gagal disimpan: '
          '${e.message ?? 'silakan coba lagi.'}',
        );
      } else {
        _showMessage(
          'Gagal mengirim tautan verifikasi: '
          '${e.message ?? 'silakan coba lagi.'}',
        );
      }
    } catch (e) {
      _showMessage('Terjadi kesalahan: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String? _validateRequiredNoSpace(String? value, String label) {
    if (value == null || value.isEmpty) {
      return '$label wajib diisi';
    }

    if (value.contains(RegExp(r'\s'))) {
      return '$label tidak boleh mengandung spasi';
    }

    return null;
  }

  String? _validateEmail(String? value) {
    final requiredError = _validateRequiredNoSpace(value, 'Email');

    if (requiredError != null) return requiredError;

    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value!)) {
      return 'Masukkan alamat email yang valid';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi';
    }

    if (value.contains(RegExp(r'\s'))) {
      return 'Password tidak boleh mengandung spasi';
    }

    if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
        !RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password harus mengandung huruf dan angka';
    }

    return null;
  }

  String? _validateConfirmPassword(String? value) {
    final passwordError = _validatePassword(value);

    if (passwordError != null) return passwordError;

    if (value != _passwordController.text) {
      return 'Konfirmasi password harus sama dengan password';
    }

    return null;
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF73007A),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 25,
              vertical: 20,
            ),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Create\nAccount',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Image.asset(
                    'assets/images/logo.png',
                    height: 100,
                  ),
                  const SizedBox(height: 55),

                  TextFormField(
                    controller: _firstNameController,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    ],
                    validator: (value) =>
                        _validateRequiredNoSpace(value, 'Nama depan'),
                    decoration: _inputDecoration(
                      hintText: 'Nama Depan',
                      icon: Icons.person,
                    ),
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _lastNameController,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    ],
                    validator: (value) =>
                        _validateRequiredNoSpace(value, 'Nama belakang'),
                    decoration: _inputDecoration(
                      hintText: 'Nama Belakang',
                      icon: Icons.person_outline,
                    ),
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    ],
                    validator: _validateEmail,
                    decoration: _inputDecoration(
                      hintText: 'Email',
                      icon: Icons.email,
                    ),
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: hidePassword,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    ],
                    validator: _validatePassword,
                    onChanged: (_) {
                      _formKey.currentState?.validate();
                    },
                    decoration: _inputDecoration(
                      hintText: 'Password',
                      icon: Icons.lock,
                      suffixIcon: IconButton(
                        icon: Icon(
                          hidePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() => hidePassword = !hidePassword);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: hideConfirmPassword,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    ],
                    validator: _validateConfirmPassword,
                    decoration: _inputDecoration(
                      hintText: 'Konfirmasi Password',
                      icon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          hideConfirmPassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() {
                            hideConfirmPassword = !hideConfirmPassword;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  SizedBox(
                    width: 180,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _signUp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                          : const Text(
                              'SIGN UP',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextButton(
                    onPressed:
                        _isLoading ? null : () => Navigator.pop(context),
                    child: const Text(
                      'Back to Login',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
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