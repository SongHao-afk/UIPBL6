import 'package:flutter/material.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../domain/entity/prediction_result.dart';
import '../widgets/scan_features_card.dart';

class ScanDetailPage extends StatelessWidget {
  const ScanDetailPage({super.key, required this.result, required this.type});
  final PredictionResult result;
  final ScanType type;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Thông số quét')),
    body: PageContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [AnalysisDetailsCard(result: result, type: type)],
      ),
    ),
  );
}
