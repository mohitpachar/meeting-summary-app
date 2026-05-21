import 'package:dio/dio.dart';

class ApiService {
  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: "http://10.50.8.156:3000",
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  )..interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        print('🌐 REQUEST: ${options.method} ${options.path}');
        print('📦 BODY: ${options.data}');
        return handler.next(options);
      },
      onResponse: (response, handler) {
        print('✅ RESPONSE: ${response.statusCode} ${response.realUri}');
        print('📄 DATA: ${response.data}');
        return handler.next(response);
      },
      onError: (error, handler) {
        print('❌ ERROR: ${error.message}');
        print('📡 STATUS: ${error.response?.statusCode}');
        print('📄 RESPONSE: ${error.response?.data}');
        return handler.next(error);
      },
    ),
  );

  static Future<Map<String, dynamic>> uploadAudio(String path) async {
    try {
      print("🚀 [UPLOAD START]");
      print("📁 File path: $path");

      FormData formData = FormData.fromMap({
        "file": await MultipartFile.fromFile(
          path,
          filename: path.split("/").last,
        ),
      });

      print("📦 FormData created");
      print("🌐 Sending request to: /api/upload");

      final response = await dio.post("/api/upload", data: formData);

      print("✅ [RESPONSE RECEIVED]");
      print("📡 Status Code: ${response.statusCode}");
      print("📄 Response Data: ${response.data}");

      return response.data;
    } catch (e) {
      print("❌ [UPLOAD ERROR]");
      print("Error: $e");
      rethrow;
    }
  }
}
