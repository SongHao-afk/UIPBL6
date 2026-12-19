import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../common/utils/url_validator.dart';
import '../../cubit/scan_cubit.dart';
import '../../cubit/scan_state.dart';

class UrlInputCard extends StatefulWidget {
  const UrlInputCard({super.key});
  @override
  State<UrlInputCard> createState() => _UrlInputCardState();
}

class _UrlInputCardState extends State<UrlInputCard> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: context.read<ScanCubit>().state.url,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _paste(ScanCubit cubit) async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted || cubit.isClosed || cubit.state.busy) {
        return;
      }
      if (data?.text != null) {
        cubit.changeUrl(data!.text!);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Không đọc được bộ nhớ tạm. Hãy dán địa chỉ thủ công.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<ScanCubit, ScanState>(
    listener: (context, state) {
      if (_controller.text != state.url) {
        _controller.value = TextEditingValue(
          text: state.url,
          selection: TextSelection.collapsed(offset: state.url.length),
        );
      }
    },
    builder: (context, state) {
      final cubit = context.read<ScanCubit>();
      final scheme = Theme.of(context).colorScheme;
      final error = state.url.isEmpty ? null : UrlValidator.error(state.url);
      final canScan = !state.busy && state.url.isNotEmpty && error == null;
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.surface,
              Color.alphaBlend(
                scheme.primary.withValues(alpha: .035),
                scheme.surface,
              ),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: scheme.primary.withValues(alpha: .18)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .06),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.travel_explore_rounded,
                    color: scheme.primary,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quét toàn bộ trang',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Xét địa chỉ, nội dung và ảnh chụp trang.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Địa chỉ trang web',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              enabled: !state.busy,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(fontSize: 15),
              onChanged: cubit.changeUrl,
              onSubmitted: (_) {
                if (canScan) {
                  FocusScope.of(context).unfocus();
                  cubit.submit();
                }
              },
              decoration: InputDecoration(
                hintText: 'Dán hoặc nhập địa chỉ',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant.withValues(alpha: .65),
                ),
                errorText: error,
                errorMaxLines: 3,
                prefixIcon: Icon(
                  Icons.link_rounded,
                  color: scheme.primary,
                  size: 21,
                ),
                suffixIcon: IconButton(
                  tooltip: state.url.isEmpty ? 'Dán địa chỉ' : 'Xoá địa chỉ',
                  onPressed: state.busy
                      ? null
                      : () {
                          if (state.url.isEmpty) {
                            _paste(cubit);
                          } else {
                            cubit.changeUrl('');
                          }
                        },
                  icon: Icon(
                    state.url.isEmpty
                        ? Icons.content_paste_rounded
                        : Icons.close_rounded,
                    size: 19,
                  ),
                ),
              ),
            ),
            if (state.url.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: state.busy ? null : () => _paste(cubit),
                  icon: const Icon(Icons.content_paste_rounded, size: 14),
                  label: const Text(
                    'Dán liên kết khác',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 4),
                child: Text(
                  'Chỉ cần tên miền như example.com cũng được.',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  disabledBackgroundColor: scheme.primary.withValues(alpha: .1),
                  disabledForegroundColor: scheme.onSurfaceVariant.withValues(
                    alpha: .6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                ),
                onPressed: canScan
                    ? () {
                        FocusScope.of(context).unfocus();
                        cubit.submit();
                      }
                    : null,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      state.busy ? Icons.radar_rounded : Icons.shield_outlined,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        state.busy ? 'Đang quét…' : 'Quét trang web',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (!state.busy) ...[
                      const SizedBox(width: 12),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Địa chỉ được gửi tới máy chủ U-PIG. Kết quả lưu trên máy này.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
