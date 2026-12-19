import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../cubit/scan_cubit.dart';
import '../../cubit/scan_state.dart';
import '../widgets/url_input_card.dart';
import '../widgets/server_status_indicator.dart';
import '../widgets/scanning_progress_card.dart';
import '../widgets/scan_error_view.dart';
import '../widgets/analysis_overview.dart';

class PhishingHomePage extends StatelessWidget {
  const PhishingHomePage({super.key, this.onOpenSettings});
  final VoidCallback? onOpenSettings;

  /// On a phone the progress and error cards open below the fold: scroll to them.
  static void _reveal(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PageContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.shield_outlined,
                  color: scheme.onPrimary,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'U-PIG',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      'Kiểm tra liên kết lừa đảo',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Cài đặt ứng dụng',
                onPressed: onOpenSettings,
                icon: const Icon(Icons.tune_rounded, size: 21),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF163248), Color(0xFF0B202D)],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFF2A535D)),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned(
                  right: -8,
                  top: -8,
                  bottom: -8,
                  child: FittedBox(
                    child: Icon(
                      Icons.security_rounded,
                      color: Color(0x142DD4BF),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kiểm tra trang web',
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.9,
                          ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Dán liên kết đáng ngờ vào đây trước khi mở.',
                      style: TextStyle(
                        color: Color(0xFFBDD0DD),
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Align(
            alignment: Alignment.centerLeft,
            child: ServerStatusIndicator(),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final scanner = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const UrlInputCard(),
                  BlocConsumer<ScanCubit, ScanState>(
                    listenWhen: (a, b) => a.phase != b.phase,
                    listener: (context, state) {
                      if (state.phase == ScanPhase.submitting ||
                          state.phase == ScanPhase.failure) {
                        _reveal(context);
                      }
                    },
                    buildWhen: (a, b) =>
                        a.phase != b.phase ||
                        a.error != b.error ||
                        a.scanId != b.scanId,
                    builder: (context, state) => state.busy
                        ? Padding(
                            padding: const EdgeInsets.only(top: 18),
                            child: ScanningProgressCard(
                              state: state,
                              onStop: context.read<ScanCubit>().stop,
                            ),
                          )
                        : state.phase == ScanPhase.failure
                        ? Padding(
                            padding: const EdgeInsets.only(top: 18),
                            child: ScanErrorView(
                              canResume: state.scanId != null,
                              message: state.error ?? 'Không quét được.',
                              onRetry: () => context.read<ScanCubit>().retry(),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              );
              const overview = SurfaceCard(child: AnalysisOverview());
              if (constraints.maxWidth >= 760) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: scanner),
                    const SizedBox(width: 20),
                    const Expanded(flex: 4, child: overview),
                  ],
                );
              }
              return Column(
                children: [scanner, const SizedBox(height: 22), overview],
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Kết quả do AI đánh giá, không phải bảo đảm an toàn.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 12,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
