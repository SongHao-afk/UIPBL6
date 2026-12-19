import 'package:dio/dio.dart';
import '../config/app_config.dart';
import 'network_interceptor.dart';

Dio createDio(String baseUrl) => Dio(
  BaseOptions(
    baseUrl: AppConfig.validateBaseUrl(baseUrl),
    followRedirects: false,
    connectTimeout: AppConfig.connectTimeout,
    receiveTimeout: AppConfig.receiveTimeout,
    sendTimeout: AppConfig.sendTimeout,
    headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
  ),
)..interceptors.add(NetworkInterceptor(AppConfig.apiKey));
