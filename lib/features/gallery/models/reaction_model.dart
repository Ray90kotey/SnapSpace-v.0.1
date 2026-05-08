import 'package:cloud_firestore/cloud_firestore.dart';

class ReactionModel {
  const ReactionModel({
    required this.userId,
    required this.type,
    required this.reactedAt,
  });

  final String userId;
  final String type;
  final DateTime reactedAt;

  factory ReactionModel.fromMap(String userId, Map<String, dynamic> map) {
    return ReactionModel(
      userId: userId,
      type: map['type'] as String? ?? 'like',
      reactedAt:
          (map['reactedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory ReactionModel.fromDoc(DocumentSnapshot doc) {
    return ReactionModel.fromMap(
        doc.id, doc.data() as Map<String, dynamic>);
  }

  Map<String, dynamic> toMap() => {
        'type': type,
        'reactedAt': Timestamp.fromDate(reactedAt),
      };
}
