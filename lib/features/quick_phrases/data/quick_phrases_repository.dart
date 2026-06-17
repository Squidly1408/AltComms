import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/entities/quick_phrase.dart';

class QuickPhrasesRepository {
  QuickPhrasesRepository._();
  static final QuickPhrasesRepository instance = QuickPhrasesRepository._();

  final _uuid = const Uuid();
  QuickPhrasesDao get _dao => AppDatabase.instance.quickPhrases;

  Future<List<QuickPhrase>> getByProfile(int profileId) async {
    final rows = await _dao.getByProfile(profileId);
    return rows.map(QuickPhrase.fromRow).toList();
  }

  Future<List<QuickPhrase>> getEmergency(int profileId) async {
    final rows = await _dao.getEmergency(profileId);
    return rows.map(QuickPhrase.fromRow).toList();
  }

  Future<QuickPhrase> create({
    required int profileId,
    required String text,
    String category = 'general',
    bool isEmergency = false,
  }) async {
    final row = QuickPhraseRow(
      uuid: _uuid.v4(),
      profileId: profileId,
      text: text,
      category: category,
      isEmergency: isEmergency,
      sortOrder: 0,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    final id = await _dao.insert(row);
    return QuickPhrase.fromRow(row.copyWith(id: id));
  }

  Future<void> update(QuickPhrase phrase) => _dao.update(phrase.toRow());

  Future<void> reorder(List<int> ids) => _dao.reorder(ids);

  Future<void> delete(int id) => _dao.delete(id);
}
