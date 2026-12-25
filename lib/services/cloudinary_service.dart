import 'dart:io';

import 'package:http/http.dart' as http;
import 'dart:convert';

import '../config/integration_config.dart';

class CloudinaryService {
  Future<String> uploadImage(File file, {String? folder}) =>
      _upload(file, resourceType: 'image', folder: folder);

  Future<String> uploadAudio(File file, {String? folder}) =>
      _upload(file, resourceType: 'video', folder: folder);

  Future<String> _upload(
    File file, {
    required String resourceType,
    String? folder,
  }) async {
    if (!IntegrationConfig.isCloudinaryConfigured) {
      throw Exception('Cloudinary is not configured.');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${IntegrationConfig.cloudinaryCloudName}/$resourceType/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = IntegrationConfig.cloudinaryUploadPreset;

    if (folder != null && folder.isNotEmpty) {
      request.fields['folder'] = folder;
    }

    request.files.add(
      await http.MultipartFile.fromPath('file', file.path),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Cloudinary upload failed (${response.statusCode}): ${response.body}',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final secureUrl = data['secure_url'] as String?;
    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Cloudinary response did not include a secure URL.');
    }
    return secureUrl;
  }
}
