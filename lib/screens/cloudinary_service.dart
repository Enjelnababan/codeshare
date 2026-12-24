import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String cloudName =
      'ytrvakuf';

  static const String uploadPreset =
      'codeshare_upload';

  static Future<String> uploadMedia(
    File mediaFile,
    bool isVideo,
  ) async {
    // =====================================================
    // CEK FILE
    // =====================================================

    if (!await mediaFile.exists()) {
      throw Exception(
        'File tidak ditemukan: ${mediaFile.path}',
      );
    }

    final String resourceType =
        isVideo ? 'video' : 'image';

    final Uri uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/'
      '$cloudName/'
      '$resourceType/'
      'upload',
    );

    // =====================================================
    // REQUEST
    // =====================================================

    final http.MultipartRequest request =
        http.MultipartRequest(
      'POST',
      uri,
    );

    request.fields['upload_preset'] =
        uploadPreset;

    // =====================================================
    // UPLOAD FILE
    // =====================================================

    final http.MultipartFile multipartFile =
        await http.MultipartFile.fromPath(
      'file',
      mediaFile.path,
    );

    request.files.add(
      multipartFile,
    );

    // =====================================================
    // KIRIM REQUEST
    // =====================================================

    final http.StreamedResponse response =
        await request.send();

    final String responseBody =
        await response.stream.bytesToString();

    // =====================================================
    // DEBUG
    // =====================================================

    print(
      'CLOUDINARY STATUS CODE: '
      '${response.statusCode}',
    );

    print(
      'CLOUDINARY RESPONSE: '
      '$responseBody',
    );

    // =====================================================
    // CEK ERROR
    // =====================================================

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        'Gagal upload ke Cloudinary: '
        '$responseBody',
      );
    }

    // =====================================================
    // PARSE RESPONSE
    // =====================================================

    final Map<String, dynamic> data =
        jsonDecode(
      responseBody,
    );

    final String? secureUrl =
        data['secure_url']?.toString();

    if (secureUrl == null ||
        secureUrl.trim().isEmpty) {
      throw Exception(
        'Cloudinary tidak mengembalikan secure_url.',
      );
    }

    return secureUrl.trim();
  }
}