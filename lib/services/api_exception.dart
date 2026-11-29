import 'dart:convert';

import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

String mapDioError(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return 'Koneksi timeout. Coba lagi.';
    case DioExceptionType.connectionError:
      return 'Tidak ada koneksi internet.';
    case DioExceptionType.badResponse:
      final code = e.response?.statusCode;
      if (code == 403 || code == 429) return 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.';
      if (code == 404) return 'Data tidak ditemukan (404).';
      return 'Server bermasalah ($code).';
    default:
      return 'Terjadi kesalahan jaringan.';
  }
}

/// GET lalu decode JSON manual. iTunes mengirim Content-Type `text/javascript`,
/// jadi Dio tidak otomatis mengubahnya menjadi Map. Karena itu pakai ResponseType.plain.
Future<dynamic> getJson(Dio dio, String path, {Map<String, dynamic>? query}) async {
  try {
    final res = await dio.get<String>(path, queryParameters: query);
    return jsonDecode(res.data ?? 'null');
  } on DioException catch (e) {
    throw ApiException(mapDioError(e));
  } on FormatException {
    throw ApiException('Format data dari server tidak dikenali.');
  }
}
