import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../profiles/presentation/providers/profiles_provider.dart';
import '../../data/quick_phrases_repository.dart';
import '../../domain/entities/quick_phrase.dart';

final quickPhrasesProvider =
    AsyncNotifierProvider<QuickPhrasesNotifier, List<QuickPhrase>>(
  QuickPhrasesNotifier.new,
);

class QuickPhrasesNotifier extends AsyncNotifier<List<QuickPhrase>> {
  QuickPhrasesRepository get _repo => QuickPhrasesRepository.instance;

  @override
  Future<List<QuickPhrase>> build() async {
    final profileAsync = ref.watch(activeProfileProvider);
    final profile = profileAsync.valueOrNull;
    if (profile == null) return [];
    return _repo.getByProfile(profile.id);
  }

  Future<void> add({
    required String text,
    String category = 'general',
    bool isEmergency = false,
  }) async {
    final profile = ref.read(activeProfileProvider).valueOrNull;
    if (profile == null) return;
    await _repo.create(
      profileId: profile.id,
      text: text,
      category: category,
      isEmergency: isEmergency,
    );
    ref.invalidateSelf();
  }

  Future<void> save(QuickPhrase phrase) async {
    await _repo.update(phrase);
    ref.invalidateSelf();
  }

  Future<void> reorder(List<int> ids) async {
    await _repo.reorder(ids);
    ref.invalidateSelf();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    ref.invalidateSelf();
  }
}
