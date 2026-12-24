import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ReportPostPage extends StatefulWidget {
  final String postId;

  const ReportPostPage({
    super.key,
    required this.postId,
  });

  @override
  State<ReportPostPage> createState() => _ReportPostPageState();
}

class _ReportPostPageState extends State<ReportPostPage> {
  String? selectedReason;

  bool isLoading = false;

  final TextEditingController descriptionController =
      TextEditingController();

  final List<String> reportReasons = [
    'Konten tidak relevan',
    'Spam',
    'Informasi palsu',
    'Konten tidak pantas',
    'Pelanggaran hak cipta',
    'Lainnya',
  ];

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> submitReport() async {
    if (selectedReason == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan pilih alasan laporan.',
          ),
        ),
      );

      return;
    }

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan login terlebih dahulu.',
          ),
        ),
      );

      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('reports')
          .add({
        'postId': widget.postId,
        'reporterId': user.uid,
        'reason': selectedReason,
        'description':
            descriptionController.text.trim(),
        'status': 'pending',
        'createdAt':
            FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Laporan berhasil dikirim.',
          ),
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengirim laporan: $error',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFFFF7F7),

      appBar: AppBar(
        backgroundColor: Colors.white,

        elevation: 0,

        centerTitle: true,

        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },

          icon: const Icon(
            Icons.arrow_back_ios_new,

            color: Colors.black,
          ),
        ),

        title: const Text(
          'Laporkan Postingan',

          style: TextStyle(
            color: Colors.black,

            fontSize: 18,

            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.all(20),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'Mengapa kamu melaporkan postingan ini?',

                      style: TextStyle(
                        fontSize: 18,

                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    const Text(
                      'Pilih alasan yang sesuai dengan masalah pada postingan.',

                      style: TextStyle(
                        color: Colors.grey,

                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(
                      height: 20,
                    ),

                    Container(
                      width: double.infinity,

                      decoration:
                          BoxDecoration(
                        color: Colors.white,

                        borderRadius:
                            BorderRadius.circular(
                          12,
                        ),
                      ),

                      child: Column(
                        children:
                            reportReasons.map(
                          (reason) {
                            return RadioListTile<
                                String>(
                              value: reason,

                              groupValue:
                                  selectedReason,

                              activeColor:
                                  Colors.blue,

                              title: Text(
                                reason,

                                style:
                                    const TextStyle(
                                  fontSize: 14,
                                ),
                              ),

                              onChanged:
                                  isLoading
                                      ? null
                                      : (value) {
                                          setState(
                                            () {
                                              selectedReason =
                                                  value;
                                            },
                                          );
                                        },
                            );
                          },
                        ).toList(),
                      ),
                    ),

                    const SizedBox(
                      height: 24,
                    ),

                    const Text(
                      'Keterangan tambahan',

                      style: TextStyle(
                        fontSize: 16,

                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),

                    const SizedBox(
                      height: 10,
                    ),

                    TextField(
                      controller:
                          descriptionController,

                      maxLines: 5,

                      enabled: !isLoading,

                      decoration:
                          InputDecoration(
                        hintText:
                            'Tulis keterangan tambahan jika diperlukan...',

                        hintStyle:
                            TextStyle(
                          color:
                              Colors.grey.shade500,

                          fontSize: 13,
                        ),

                        filled: true,

                        fillColor: Colors.white,

                        contentPadding:
                            const EdgeInsets.all(
                          15,
                        ),

                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(
                            12,
                          ),

                          borderSide:
                              BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding:
                  const EdgeInsets.fromLTRB(
                20,
                10,
                20,
                20,
              ),

              child: SizedBox(
                width: double.infinity,

                height: 50,

                child: ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : submitReport,

                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        Colors.blue,

                    foregroundColor:
                        Colors.white,

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        25,
                      ),
                    ),
                  ),

                  child: isLoading
                      ? const SizedBox(
                          width: 24,

                          height: 24,

                          child:
                              CircularProgressIndicator(
                            color: Colors.white,

                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Kirim Laporan',

                          style: TextStyle(
                            fontSize: 16,

                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}