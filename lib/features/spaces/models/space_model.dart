import 'package:cloud_firestore/cloud_firestore.dart';

class SpaceModel {
  const SpaceModel({
    required this.id,
    required this.name,
    this.description,
    this.coverImageUrl,
    required this.eventDate,
    required this.location,
    required this.joinCode,
    required this.qrData,
    required this.hostId,
    this.isClosed = false,
    this.approvalRequired = false,
    required this.joinMode,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? description;
  final String? coverImageUrl;
  final DateTime eventDate;
  final String location;
  final String joinCode;
  final String qrData;
  final String hostId;
  final bool isClosed;
  final bool approvalRequired;
  final String joinMode;
  final DateTime createdAt;

  factory SpaceModel.fromMap(String id, Map<String, dynamic> map) {
    return SpaceModel(
      id: id,
      name: map['name'] as String? ?? '',
      description: map['description'] as String?,
      coverImageUrl: map['coverImageUrl'] as String?,
      eventDate:
          (map['eventDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      location: map['location'] as String? ?? '',
      joinCode: map['joinCode'] as String? ?? '',
      qrData: map['qrData'] as String? ?? '',
      hostId: map['hostId'] as String? ?? '',
      isClosed: map['isClosed'] as bool? ?? false,
      approvalRequired: map['approvalRequired'] as bool? ?? false,
      joinMode: map['joinMode'] as String? ?? 'open',
      createdAt:
          (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory SpaceModel.fromDoc(DocumentSnapshot doc) {
    return SpaceModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'coverImageUrl': coverImageUrl,
        'eventDate': Timestamp.fromDate(eventDate),
        'location': location,
        'joinCode': joinCode,
        'qrData': qrData,
        'hostId': hostId,
        'isClosed': isClosed,
        'approvalRequired': approvalRequired,
        'joinMode': joinMode,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  SpaceModel copyWith({
    String? name,
    String? description,
    String? coverImageUrl,
    DateTime? eventDate,
    String? location,
    bool? isClosed,
    bool? approvalRequired,
    String? joinMode,
  }) {
    return SpaceModel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      eventDate: eventDate ?? this.eventDate,
      location: location ?? this.location,
      joinCode: joinCode,
      qrData: qrData,
      hostId: hostId,
      isClosed: isClosed ?? this.isClosed,
      approvalRequired: approvalRequired ?? this.approvalRequired,
      joinMode: joinMode ?? this.joinMode,
      createdAt: createdAt,
    );
  }
}
