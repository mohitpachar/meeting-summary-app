import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_service.dart';

class StorageUploadService {
  static Future<Map<String, dynamic>?> _getSignature(String projectId) async {
    try {
      final res = await ApiService.dio
          .get('/api/upload-signature?projectId=$projectId');
      return Map<String, dynamic>.from(res.data);
    } catch (e) {
      print('Signature error: $e');
      return null;
    }
  }

  static Future<String?> uploadAudio(
      String localPath, String projectId) async {
    try {
      final params = await _getSignature(projectId);
      if (params == null) return null;

      final cloudName = params['cloud_name'];
      final url = Uri.parse(
          'https://api.cloudinary.com/v1_1/$cloudName/video/upload');

      final request = http.MultipartRequest('POST', url);
      request.fields['api_key'] = params['api_key'].toString();
      request.fields['timestamp'] = params['timestamp'].toString();
      request.fields['signature'] = params['signature'].toString();
      request.fields['folder'] = params['folder'].toString();

      final file = await http.MultipartFile.fromPath('file', localPath);
      request.files.add(file);

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['secure_url'] as String;
      } else {
        print('Cloudinary error: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Upload error: $e');
      return null;
    }
  }
}