import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../domain/entity/prediction_result.dart';

typedef ScreenshotLoader = Future<Uint8List> Function(String path);

/// The viewport screenshot the server captured during a Full Scan. Without one,
/// ScanFeaturesCard says why.
class CapturedScreenshotCard extends StatefulWidget {
  const CapturedScreenshotCard({super.key, required this.result, this.loader});
  final PredictionResult result;
  final ScreenshotLoader? loader;

  @override
  State<CapturedScreenshotCard> createState() => _CapturedScreenshotCardState();
}

class _CapturedScreenshotCardState extends State<CapturedScreenshotCard> {
  Future<Uint8List>? _image;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant CapturedScreenshotCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result.screenshotUrl != widget.result.screenshotUrl) _load();
  }

  void _load() {
    final path = widget.result.screenshotUrl;
    final loader = widget.loader;
    _image = path == null || loader == null ? null : loader(path);
  }

  void _openFull(Uint8List bytes) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Ảnh chụp trang')),
        body: InteractiveViewer(
          maxScale: 6,
          child: Center(child: Image.memory(bytes)),
        ),
      ),
    ),
  );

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
              Icon(
                Icons.photo_camera_outlined,
                size: 21,
                color: scheme.primary,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Ảnh chụp trang',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_image == null)
            Text('Không tải được ảnh chụp.', style: note)
          else ...[
            Text(
              'Trang trông như thế này khi máy chủ mở. Bấm vào ảnh để phóng to.',
              style: note,
            ),
            const SizedBox(height: 14),
            FutureBuilder<Uint8List>(
              future: _image,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(
                    'Không tải được ảnh chụp. Máy chủ chỉ giữ ảnh khoảng 1 giờ sau khi quét và mất khi khởi động lại.',
                    style: note,
                  );
                }
                final bytes = snapshot.data;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: bytes == null
                        ? ColoredBox(
                            color: scheme.surfaceContainerHighest,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : Semantics(
                            button: true,
                            label: 'Phóng to ảnh chụp',
                            child: InkWell(
                              onTap: () => _openFull(bytes),
                              child: Image.memory(
                                bytes,
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                                gaplessPlayback: true,
                                semanticLabel:
                                    'Ảnh chụp ${widget.result.finalUrl ?? widget.result.url}',
                              ),
                            ),
                          ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
