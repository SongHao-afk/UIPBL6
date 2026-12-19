import '../../../../common/theme/app_theme.dart';
import '../../domain/entity/prediction_result.dart';

/// What a scan result means, in words. Uses the levels and headlines of `build_explanation` in the
/// backend (app/explanation.py), so the verdict agrees with the explanation, also for saved scans
/// whose explanation has expired.
class ResultVerdict {
  const ResultVerdict._(
    this.tone,
    this.headline,
    this.shortLabel,
    this.message,
  );

  factory ResultVerdict.of(PredictionResult result) {
    final urlOnly = !result.features.html && !result.features.screenshot;
    const basis =
        'Kết quả chỉ dựa vào địa chỉ, chưa xét được nội dung hay ảnh chụp trang.';
    if (result.label == PredictionLabel.phishing) {
      final high = result.probability >= _highLevel;
      final message = high
          ? 'Đừng nhập mật khẩu, số thẻ hay mã OTP, và đừng chuyển tiền trên trang này.'
          : 'Điểm nghi ngờ đã vượt ngưỡng cảnh báo nhưng chưa ở mức cao. Hãy kiểm tra kỹ địa chỉ trước khi nhập thông tin.';
      return ResultVerdict._(
        high ? RiskTone.danger : RiskTone.caution,
        high ? 'Nhiều khả năng là trang lừa đảo' : 'Trang này đáng nghi',
        high ? 'Lừa đảo' : 'Đáng nghi',
        urlOnly ? '$message $basis' : message,
      );
    }
    if (urlOnly) {
      return const ResultVerdict._(
        RiskTone.caution,
        'Chưa đủ thông tin để kết luận',
        'Chưa đủ thông tin',
        basis,
      );
    }
    if (result.probability >= result.threshold / 2) {
      return const ResultVerdict._(
        RiskTone.safe,
        'Chưa đủ dấu hiệu lừa đảo, nhưng nên cẩn thận',
        'Nên cẩn thận',
        'Điểm nghi ngờ nằm sát mức cảnh báo.',
      );
    }
    return const ResultVerdict._(
      RiskTone.safe,
      'Chưa thấy dấu hiệu lừa đảo',
      'Chưa thấy dấu hiệu',
      'Đây là đánh giá tự động, không phải bảo đảm an toàn.',
    );
  }

  static const _highLevel = .8;

  final RiskTone tone;
  final String headline;

  /// For list rows.
  final String shortLabel;
  final String message;
}

/// Why the crawler has no HTML or screenshot, from `html_status` / `screenshot_status`.
String captureReason(String status) {
  final blocked = RegExp(r'^HTTP_(\d{3})_BLOCKED$').firstMatch(status);
  if (blocked != null) {
    return 'Trang chặn máy tự động (HTTP ${blocked.group(1)})';
  }
  final http = RegExp(r'^HTTP_(\d{3})$').firstMatch(status);
  if (http != null) return 'Trang trả về lỗi (HTTP ${http.group(1)})';
  if (status.startsWith('BLANK')) return 'Trang trắng lúc chụp';
  return switch (status) {
    'BOT_CHALLENGE' => 'Trang hiện bước kiểm tra robot thay vì nội dung',
    'ERROR_PAGE' => 'Trang trả về trang báo lỗi',
    'BROWSER_TIMEOUT' || 'REQUEST_TIMEOUT' => 'Trang phản hồi quá lâu',
    'DIFFERENT_FINAL_URL_SKIPPED' || 'CROSS_MODAL_DIFFERENT_FINAL_URL' =>
      'Bỏ qua vì trình duyệt bị chuyển sang trang khác',
    'BLOCKED_OUTBOUND_URL' => 'Quy tắc an toàn mạng không cho mở địa chỉ này',
    'TOO_MANY_REDIRECTS' ||
    'REDIRECT_MISSING_LOCATION' => 'Trang chuyển hướng bị lỗi',
    'NON_HTML_CONTENT' => 'Địa chỉ này không phải một trang web',
    'NOT_REQUESTED' => 'Lần quét này không yêu cầu',
    _ => 'Không lấy được ($status)',
  };
}

/// Backend warnings are fixed English sentences; an unknown one is shown as it is.
String warningText(String warning) => switch (warning) {
  'Website capture failed; used URL-only inference' =>
    'Máy chủ không mở được trang nên chỉ chấm điểm theo địa chỉ.',
  'Multimodal preprocessing/inference failed; used URL-only scoring' =>
    'Máy chủ không xử lý được nội dung trang nên chỉ chấm điểm theo địa chỉ.',
  'An outbound page request was blocked by network safety rules' =>
    'Một số yêu cầu của trang bị quy tắc an toàn mạng chặn.',
  _ => warning,
};

String modeText(AnalysisMode mode) => switch (mode) {
  AnalysisMode.url => 'Địa chỉ',
  AnalysisMode.urlHtml => 'Địa chỉ + nội dung',
  AnalysisMode.urlImage => 'Địa chỉ + ảnh chụp',
  AnalysisMode.full => 'Địa chỉ + nội dung + ảnh chụp',
};
