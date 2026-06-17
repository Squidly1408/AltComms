import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/prediction_engine.dart';
import '../../../communication/presentation/providers/communication_provider.dart';

/// Exposes the singleton engine — callers can call methods directly.
final predictionEngineProvider = Provider<PredictionEngine>(
  (_) => PredictionEngine.instance,
);

/// Reactive list of next-word suggestions based on the current message bar.
///
/// Recomputes whenever the message bar changes.
final predictionsProvider = Provider<List<String>>((ref) {
  final engine = ref.watch(predictionEngineProvider);
  final items = ref.watch(messageBarProvider);

  // Extract normalised words from all message items
  final context = items
      .expand((item) => item.speechText.split(RegExp(r'\s+')))
      .where((w) => w.isNotEmpty)
      .toList();

  return engine.predict(context);
});
