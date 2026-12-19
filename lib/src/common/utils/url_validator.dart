abstract final class UrlValidator {
  static String normalize(String input) {
    var value = input.trim();
    if (value.isEmpty) throw const FormatException('Nhập địa chỉ trang web.');
    if (value.length > 2048) {
      throw const FormatException('Địa chỉ dài quá 2048 ký tự.');
    }
    if (RegExp(r'\s|[\x00-\x1f\x7f\\]').hasMatch(value) ||
        RegExp(r'%(?![0-9a-fA-F]{2})').hasMatch(value)) {
      throw const FormatException('Địa chỉ có ký tự không hợp lệ.');
    }
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(value)) {
      value = 'https://$value';
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme.toLowerCase()) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw const FormatException(
        'Địa chỉ phải là trang web HTTP hoặc HTTPS, không kèm tài khoản.',
      );
    }
    try {
      if (uri.port < 1 || uri.port > 65535) {
        throw const FormatException('Cổng trong địa chỉ không hợp lệ.');
      }
    } on FormatException {
      throw const FormatException('Cổng trong địa chỉ không hợp lệ.');
    }
    if (value.length > 2048) {
      throw const FormatException(
        'Địa chỉ dài quá 2048 ký tự, tính cả https://.',
      );
    }
    return uri.toString();
  }

  static String? error(String value) {
    try {
      normalize(value);
      return null;
    } on FormatException catch (e) {
      return e.message;
    }
  }
}
