import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://backendpabp-production.up.railway.app/api/',
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      validateStatus: (status) {
        return status != null && status < 500;
      },
    ),
  );

  ApiService() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('token');

          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          // DEBUG: Cetak setiap request untuk melihat apakah data terkirim
          print("API Request: ${options.method} ${options.path}");
          if (options.data is FormData) {
            print("Sending FormData (Upload File)");
          }

          options.headers['Accept'] = 'application/json';

          // Biarkan Dio menangani Content-Type secara otomatis untuk FormData
          // agar "boundary" terpasang dengan benar.
          if (options.data is! FormData) {
            options.headers['Content-Type'] = 'application/json';
          }

          return handler.next(options);
        },
        onResponse: (response, handler) {
          // DEBUG: Cetak respon dari server untuk cek link foto
          print(
            "API Response [${response.statusCode}]: ${response.requestOptions.path}",
          );
          print("Data: ${response.data}");
          return handler.next(response);
        },
        onError: (DioException e, handler) {
          if (e.response?.statusCode == 401) {
            print("Unauthorized: Token expired or invalid");
          }
          return handler.next(e);
        },
      ),
    );
  }

  Dio get dio => _dio;
}
