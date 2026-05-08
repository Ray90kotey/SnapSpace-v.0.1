import 'package:cloud_firestore/cloud_firestore.dart';

class MemberModel {
  const MemberModel({
    required this.userId,
    required this.role,
    required this.joinedAt,
    required this.status,
  });

  final String userId;
  final String role;
  final DateTime joinedAt;
  final String status;

  bool get isHost => role == 'host';
  bool get isAdmin => role == 'admin' || role == 'host';
  bool get isActive => status == 'active';
  bool get isPending => status == 'pending';

  factory MemberModel.fromMap(String userId, Map<String, dynamic> map) {
    return MemberModel(
      userId: userId,
      role: map['role'] as String? ?? 'member',
      joinedAt: (map['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: map['status'] as String? ?? 'active',
    );
  }

  factory MemberModel.fromDoc(DocumentSnapshot doc) {
    return MemberModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'role': role,
        'joinedAt': Timestamp.fromDate(joinedAt),
        'status': status,
      };

  MemberModel copyWith({String? role, String? status}) {
    return MemberModel(
      userId: userId,
      role: role ?? this.role,
      joinedAt: joinedAt,
      status: status ?? this.status,
    );
  }
}
