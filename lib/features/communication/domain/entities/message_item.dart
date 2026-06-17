import 'package:equatable/equatable.dart';

class MessageItem extends Equatable {
  final String id;
  final String label;
  final String speechText;
  final String? imagePath;
  final String? imageUrl;
  final int? symbolId;
  final DateTime addedAt;

  const MessageItem({
    required this.id,
    required this.label,
    required this.speechText,
    this.imagePath,
    this.imageUrl,
    this.symbolId,
    required this.addedAt,
  });

  String get displayText => label;

  @override
  List<Object?> get props => [id];
}
