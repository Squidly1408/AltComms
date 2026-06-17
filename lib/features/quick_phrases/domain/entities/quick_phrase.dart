import '../../../../core/database/daos/quick_phrases_dao.dart';

class QuickPhrase {
  final int id;
  final String uuid;
  final int profileId;
  final String text;
  final String category;
  final bool isEmergency;
  final int sortOrder;
  final DateTime createdAt;

  const QuickPhrase({
    required this.id,
    required this.uuid,
    required this.profileId,
    required this.text,
    this.category = 'general',
    this.isEmergency = false,
    this.sortOrder = 0,
    required this.createdAt,
  });

  factory QuickPhrase.fromRow(QuickPhraseRow row) => QuickPhrase(
        id: row.id!,
        uuid: row.uuid,
        profileId: row.profileId,
        text: row.text,
        category: row.category,
        isEmergency: row.isEmergency,
        sortOrder: row.sortOrder,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
      );

  QuickPhraseRow toRow() => QuickPhraseRow(
        id: id,
        uuid: uuid,
        profileId: profileId,
        text: text,
        category: category,
        isEmergency: isEmergency,
        sortOrder: sortOrder,
        createdAt: createdAt.millisecondsSinceEpoch,
      );

  QuickPhrase copyWith({
    String? text,
    String? category,
    bool? isEmergency,
    int? sortOrder,
  }) =>
      QuickPhrase(
        id: id,
        uuid: uuid,
        profileId: profileId,
        text: text ?? this.text,
        category: category ?? this.category,
        isEmergency: isEmergency ?? this.isEmergency,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
      );
}
