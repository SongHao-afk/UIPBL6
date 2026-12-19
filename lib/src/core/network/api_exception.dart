import 'dart:async';
import 'package:http_parser/http_parser.dart' show parseHttpDate;
import 'package:dio/dio.dart';
import '../../module/phishing/domain/entity/scan_failure.dart';

abstract final class ApiException {
  static ScanFailure map(Object error) {
    if (error is ScanFailure) return error;
    if (error is TimeoutException) {
      return const ScanFailure(
        FailureKind.timeout,
        'Quét quá lâu chưa xong. Kiểm tra kết nối rồi thử lại.',
      );
    }
    if (error is FormatException || error is TypeError) {
      return const ScanFailure(
        FailureKind.malformed,
        'Máy chủ trả về dữ liệu không đúng định dạng.',
      );
    }
    if (error is DioException) {
      final code = error.response?.statusCode;
      switch (code) {
        case 401:
          return const ScanFailure(
            FailureKind.authentication,
            'Máy chủ từ chối khoá API của ứng dụng. Kiểm tra APP_API_KEY trong .env rồi build lại.',
          );
        case 404:
          return const ScanFailure(
            FailureKind.notFound,
            'Lần quét này không còn trên máy chủ. Hãy quét lại.',
          );
        case 422:
          return ScanFailure(
            FailureKind.validation,
            _rejectedUrl(error.response?.data),
          );
        case 429:
          final delay = retryAfter(
            error.response?.headers.value('retry-after'),
          );
          return ScanFailure(
            FailureKind.queueFull,
            'Máy chủ đang bận. ${delay == null ? 'Thử lại sau ít phút.' : 'Thử lại sau ${delay.inSeconds} giây.'}',
            retryAfter: delay,
          );
        case 503:
          return const ScanFailure(
            FailureKind.unavailable,
            'Máy chủ đang chạy nhưng mô hình chưa sẵn sàng. Thử lại sau.',
          );
      }
      if (code != null && code >= 500) {
        return const ScanFailure(
          FailureKind.server,
          'Máy chủ gặp lỗi khi phân tích. Thử lại sau.',
        );
      }
      if ([
        DioExceptionType.connectionTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.sendTimeout,
      ].contains(error.type)) {
        return const ScanFailure(
          FailureKind.timeout,
          'Máy chủ phản hồi quá lâu. Kiểm tra kết nối mạng.',
        );
      }
      if (error.type == DioExceptionType.badResponse) {
        return const ScanFailure(
          FailureKind.server,
          'Máy chủ từ chối yêu cầu này.',
        );
      }
      return const ScanFailure(
        FailureKind.network,
        'Không kết nối được máy chủ. Kiểm tra mạng và xem máy chủ có đang chạy không.',
      );
    }
    return const ScanFailure(
      FailureKind.unknown,
      'Có lỗi xảy ra. Thử lại nhé.',
    );
  }

  /// The backend says why it refused a URL in `detail` (app/url_safety.py).
  static String _rejectedUrl(Object? data) {
    final detail = data is Map && data['detail'] is String
        ? data['detail'] as String
        : '';
    if (detail.contains('could not be resolved') ||
        detail.contains('no usable public IP')) {
      return 'Không tìm thấy trang này. Kiểm tra lại địa chỉ, có thể tên miền gõ sai hoặc không còn hoạt động.';
    }
    if (detail.contains('rivate') || detail.contains('internal')) {
      return 'Địa chỉ này thuộc mạng nội bộ. Chỉ quét được trang web công khai.';
    }
    if (detail.contains('standard HTTP/HTTPS ports')) {
      return 'Chỉ quét được trang dùng cổng mặc định (80 hoặc 443).';
    }
    return 'Máy chủ không nhận địa chỉ này. Kiểm tra lại, chỉ quét được trang web công khai.';
  }

  static Duration? retryAfter(String? value) {
    if (value == null) return null;
    final seconds = int.tryParse(value);
    if (seconds != null) return Duration(seconds: seconds.clamp(0, 3600));
    try {
      return Duration(
        seconds: parseHttpDate(
          value,
        ).difference(DateTime.now().toUtc()).inSeconds.clamp(0, 3600),
      );
    } catch (_) {
      return null;
    }
  }
}
