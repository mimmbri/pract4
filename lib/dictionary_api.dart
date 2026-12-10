import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

class ApiKey {
  String value = const String.fromEnvironment('API_NINJAS_KEY').trim();
}

class ApiKeyInterceptor extends Interceptor {
  ApiKeyInterceptor(this.apiKey);

  final ApiKey apiKey;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.uri.scheme == 'https' &&
        options.uri.host == 'api.api-ninjas.com' &&
        apiKey.value.isNotEmpty) {
      options.headers['X-Api-Key'] = apiKey.value;
    }
    handler.next(options);
  }
}

class DictionaryApi {
  DictionaryApi(this._dio);

  final Dio _dio;

  Future<String?> lookup(String word) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v1/dictionary',
      queryParameters: {'word': word},
    );
    final data = response.data;
    if (data == null ||
        data['valid'] is! bool ||
        data['definition'] is! String) {
      throw const FormatException('Unexpected Dictionary API response');
    }
    final definition = (data['definition'] as String).trim();
    return data['valid'] == true && definition.isNotEmpty ? definition : null;
  }
}

final services = GetIt.instance;

void configureDependencies() {
  services.registerSingleton(ApiKey());
  services.registerLazySingleton<Dio>(() {
    return Dio(
        BaseOptions(
          baseUrl: 'https://api.api-ninjas.com',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          followRedirects: false,
          headers: {'Accept': 'application/json'},
        ),
      )
      ..interceptors.addAll([
        ApiKeyInterceptor(services<ApiKey>()),
        PrettyDioLogger(
          enabled: kDebugMode,
          requestHeader: false,
          responseHeader: false,
          responseBody: false,
          logPrint: (message) => debugPrint(message.toString()),
        ),
      ]);
  });
  services.registerLazySingleton(() => DictionaryApi(services<Dio>()));
}
