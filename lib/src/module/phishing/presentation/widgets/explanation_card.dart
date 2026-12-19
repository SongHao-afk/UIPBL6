import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../common/theme/app_theme.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../domain/entity/prediction_result.dart';
import '../../domain/entity/scan_explanation.dart';
import '../../domain/entity/scan_failure.dart';
import '../utils/result_verdict.dart';
import 'prediction_result_card.dart' show RiskToneIcon;

typedef ExplanationLoader = Future<ScanExplanation> Function(String path);

/// Vietnamese explanation of a Full Scan for ordinary users: the conclusion, what the page shows,
/// why that matters and what to do. The text is ready right after the scan; this card keeps
/// polling while the server looks up public sources, then shows them under each sign.
class ExplanationCard extends StatefulWidget {
  const ExplanationCard({
    super.key,
    required this.result,
    this.loader,
    this.pollInterval = const Duration(seconds: 3),
    this.maxWait = const Duration(minutes: 10),
  });
  final PredictionResult result;
  final ExplanationLoader? loader;
  final Duration pollInterval;
  final Duration maxWait;

  @override
  State<ExplanationCard> createState() => _ExplanationCardState();
}

class _ExplanationCardState extends State<ExplanationCard> {
  ScanExplanation? _explanation;
  String? _problem;
  Timer? _timer;
  Timer? _deadline;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _poll();
  }

  @override
  void didUpdateWidget(covariant ExplanationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result.explanationUrl != widget.result.explanationUrl) {
      _poll();
    }
  }

  void _stopPolling() {
    _run++;
    _timer?.cancel();
    _deadline?.cancel();
  }

  @override
  void dispose() {
    _stopPolling();
    super.dispose();
  }

  void _poll() {
    _stopPolling();
    final run = _run;
    final path = widget.result.explanationUrl;
    final loader = widget.loader;
    _explanation = null;
    _problem = null;
    if (path == null || loader == null) return;
    var errors = 0;
    bool active() => mounted && run == _run;

    // Bound the whole wait, including a GET that has not returned yet.
    _deadline = Timer(widget.maxWait, () {
      if (!active()) return;
      _stopPolling();
      final wait = widget.maxWait;
      final duration = wait.inSeconds % 60 == 0
          ? '${wait.inMinutes} phút'
          : '${wait.inSeconds} giây';
      setState(
        () => _problem =
            'Phần giải thích chưa xong sau $duration. Mở lại kết quả này sau để xem.',
      );
    });

    Future<void> fetch() async {
      try {
        final explanation = await loader(path);
        if (!active()) return;
        setState(() => _explanation = explanation);
        errors = 0;
        if (!explanation.pending) return _stopPolling();
      } on ScanFailure catch (failure) {
        if (!active()) return;
        if (failure.kind == FailureKind.notFound) {
          setState(
            () => _problem =
                'Phần giải thích đã hết hạn: máy chủ chỉ giữ kết quả quét khoảng 1 giờ và mất khi khởi động lại.',
          );
          return _stopPolling();
        }
        if (++errors > 3) {
          setState(
            () => _problem =
                'Không tải được phần giải thích (${failure.message}).',
          );
          return _stopPolling();
        }
      } catch (_) {
        if (!active()) return;
        if (++errors > 3) {
          setState(
            () => _problem =
                'Máy chủ trả về phần giải thích không đúng định dạng.',
          );
          return _stopPolling();
        }
      }
      _timer = Timer(widget.pollInterval, fetch);
    }

    unawaited(fetch());
  }

  Future<void> _open(String link) async {
    try {
      final uri = Uri.parse(link);
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Keep the result visible when no browser is available.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được tài liệu nguồn.')),
      );
    }
  }

  List<Widget> _content(TextStyle note) {
    final explanation = _explanation;
    final body = explanation?.body;
    if (widget.result.explanationUrl == null || widget.loader == null) {
      return [
        Text(
          'Lần quét này không có phần giải thích: máy chủ không tạo được, hoặc đây là kết quả cũ.',
          style: note,
        ),
      ];
    }
    if (body != null) {
      return [
        _Explanation(
          body: body,
          // The verdict card above already says it.
          showHeadline:
              body.headline != ResultVerdict.of(widget.result).headline,
          note: note,
          onOpen: _open,
        ),
        // The explanation stays; only its sources are late or missing.
        if (_problem != null || !explanation!.pending) ...[
          if (_problem != null || explanation!.error != null) ...[
            const SizedBox(height: 12),
            Text(
              'Chưa lấy được nguồn dẫn chứng. Quét lại trang này để thử lần nữa.',
              style: note,
            ),
          ],
        ] else ...[
          const SizedBox(height: 16),
          Text('Đang tìm nguồn dẫn chứng uy tín…', style: note),
          const SizedBox(height: 8),
          const LinearProgressIndicator(),
        ],
        const SizedBox(height: 8),
        _Technical(body: body, error: explanation?.error, note: note),
      ];
    }
    if (_problem != null) return [Text(_problem!, style: note)];
    if (explanation == null || explanation.pending) {
      return [
        Text('Đang tạo phần giải thích…', style: note),
        const SizedBox(height: 12),
        const LinearProgressIndicator(),
      ];
    }
    final detail = explanation.error ?? explanation.reason;
    return [
      Text(
        'Không có giải thích cho lần quét này${detail == null ? '' : ' ($detail)'}. '
        'Kết quả quét ở trên vẫn giữ nguyên.',
        style: note,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final note = TextStyle(
      fontSize: 12,
      height: 1.5,
      color: scheme.onSurfaceVariant,
    );
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, size: 21, color: scheme.primary),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Giải thích kết quả',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._content(note),
        ],
      ),
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation({
    required this.body,
    required this.showHeadline,
    required this.note,
    required this.onOpen,
  });
  final ExplanationBody body;
  final bool showHeadline;
  final TextStyle note;
  final Future<void> Function(String link) onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Headings follow the label, not the colour: a BENIGN scan from the
    // address alone is shown in amber, but its reasons still explain BENIGN.
    final low = body.benign ?? body.level == SuspicionLevel.low;
    final tone = switch (body.level) {
      SuspicionLevel.high => RiskTone.danger,
      SuspicionLevel.medium => RiskTone.caution,
      SuspicionLevel.low => RiskTone.safe,
    };
    final color = AppTheme.tone(context, tone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeadline) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(tone.icon, size: 24, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  body.headline,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        if (body.summary != null)
          Text(body.summary!, style: const TextStyle(height: 1.5)),
        if (body.reasons.isNotEmpty) ...[
          _Heading(
            low
                ? 'Vì sao chưa thấy đáng ngờ'
                : 'Dấu hiệu khiến trang bị nghi ngờ',
          ),
          for (final sign in body.reasons)
            _SignView(sign: sign, color: color, note: note, onOpen: onOpen),
        ],
        if (body.facts.isNotEmpty) ...[
          _Heading(low ? 'Cần để ý' : 'Trang này còn có'),
          if (!low)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Các điểm này có trên trang nhưng không phải lý do chính của kết quả.',
                style: note,
              ),
            ),
          for (final sign in body.facts)
            _SignView(
              sign: sign,
              color: scheme.onSurfaceVariant,
              note: note,
              onOpen: onOpen,
            ),
        ],
        if (body.advice.isNotEmpty) ...[
          const _Heading('Bạn nên làm gì'),
          for (final line in body.advice)
            _Bullet(
              icon: Icons.check,
              color: scheme.primary,
              child: Text(line, style: const TextStyle(height: 1.5)),
            ),
          if (body.ifHarmed != null)
            _Bullet(
              icon: Icons.priority_high,
              color: color,
              child: Text(
                body.ifHarmed!,
                style: const TextStyle(
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (body.adviceSource != null)
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: _SourceView(
                source: body.adviceSource!,
                note: note,
                onOpen: onOpen,
              ),
            ),
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
  );
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.icon, required this.color, required this.child});
  final IconData icon;
  final Color color;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3, right: 10),
          child: Icon(icon, size: 16, color: color),
        ),
        Expanded(child: child),
      ],
    ),
  );
}

class _SignView extends StatelessWidget {
  const _SignView({
    required this.sign,
    required this.color,
    required this.note,
    required this.onOpen,
  });
  final ExplanationSign sign;
  final Color color;
  final TextStyle note;
  final Future<void> Function(String link) onOpen;

  /// How much the model relied on this sign; null for things it did not use.
  String? get _influence => switch (sign.influence) {
    'strong' => 'Ảnh hưởng nhiều tới kết quả',
    'medium' => 'Ảnh hưởng vừa tới kết quả',
    'weak' => 'Ảnh hưởng ít tới kết quả',
    _ => null,
  };

  @override
  Widget build(BuildContext context) => _Bullet(
    icon: Icons.circle,
    color: color,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          sign.title,
          style: const TextStyle(height: 1.4, fontWeight: FontWeight.w600),
        ),
        if (_influence case final influence?) ...[
          const SizedBox(height: 2),
          Text(
            influence,
            style: note.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ],
        if (sign.seen != null) ...[
          const SizedBox(height: 2),
          Text(sign.seen!, style: note.copyWith(fontSize: 13)),
        ],
        if (sign.why != null) ...[
          const SizedBox(height: 2),
          Text(sign.why!, style: const TextStyle(height: 1.5)),
        ],
        if (sign.source != null)
          _SourceView(source: sign.source!, note: note, onOpen: onOpen),
      ],
    ),
  );
}

class _SourceView extends StatelessWidget {
  const _SourceView({
    required this.source,
    required this.note,
    required this.onOpen,
  });
  final ExplanationSource source;
  final TextStyle note;
  final Future<void> Function(String link) onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 4),
      Text(
        // Published figures are our wording, so only real quotes get quotation marks.
        source.quote == null
            ? source.text!
            : '“${source.text ?? source.quote}”',
        style: note.copyWith(
          fontSize: 13,
          fontStyle: source.quote == null ? null : FontStyle.italic,
        ),
      ),
      TextButton.icon(
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
        ),
        onPressed: () => onOpen(source.url),
        icon: const Icon(Icons.open_in_new, size: 16),
        label: Text(
          'Nguồn: ${source.title}',
          style: const TextStyle(fontSize: 12),
        ),
      ),
    ],
  );
}

/// Numbers for the curious (and for debugging), closed by default.
class _Technical extends StatelessWidget {
  const _Technical({
    required this.body,
    required this.error,
    required this.note,
  });
  final ExplanationBody body;
  final String? error;
  final TextStyle note;

  @override
  Widget build(BuildContext context) {
    final quotes = <String>{
      for (final source in [
        for (final sign in [...body.reasons, ...body.facts]) sign.source,
        body.adviceSource,
      ])
        if (source?.text != null && source?.quote != null)
          '${source!.title}: “${source.quote}”',
    };
    return Material(
      type: MaterialType.transparency,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          title: const Text(
            'Chi tiết kỹ thuật',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          children: [
            for (final line in body.technical)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${line.label}: ${line.value}', style: note),
              ),
            for (final quote in quotes)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('Nguyên văn, $quote', style: note),
              ),
            for (final line in body.notes) Text(line, style: note),
            if (error != null) Text('Nguồn dẫn chứng: $error', style: note),
          ],
        ),
      ),
    );
  }
}
