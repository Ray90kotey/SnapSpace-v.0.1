import 'package:cloud_firestore/cloud_firestore.dart';

class PhotoModel {
  const PhotoModel({
    required this.id,
    required this.spaceId,
    required this.imageUrl,
    this.thumbnailUrl,
    required this.uploadedBy,
    required this.uploadedAt,
    this.caption,
    required this.status,
    this.likesCount = 0,
    this.reactionsCount = 0,
    this.uploaderName,
  });

  final String id;
  final String spaceId;
  final String imageUrl;
  final String? thumbnailUrl;
  final String uploadedBy;
  final DateTime uploadedAt;
  final String? caption;
  final String status;
  final int likesCount;
  final int reactionsCount;
  final String? uploaderName;

  bool get isApproved => status == 'approved';
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';

  factory PhotoModel.fromMap(String id, String spaceId, Map<String, dynamic> map) {
    return PhotoModel(
      id: id,
      spaceId: spaceId,
      imageUrl: map['imageUrl'] as String? ?? '',
      thumbnailUrl: map['thumbnailUrl'] as String?,
      uploadedBy: map['uploadedBy'] as String? ?? '',
      uploadedAt:
          (map['uploadedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      caption: map['caption'] as String?,
      status: map['status'] as String? ?? 'approved',
      likesCount: (map['likesCount'] as num?)?.toInt() ?? 0,
      reactionsCount: (map['reactionsCount'] as num?)?.toInt() ?? 0,
      uploaderName: map['uploaderName'] as String?,
    );
  }

  factory PhotoModel.fromDoc(DocumentSnapshot doc, String spaceId) {
    return PhotoModel.fromMap(
        doc.id, spaceId, doc.data() as Map<String, dynamic>);
  }

  Map<String, dynamic> toMap() => {
        'imageUrl': imageUrl,
        'thumbnailUrl': thumbnailUrl,
        'uploadedBy': uploadedBy,
        'uploadedAt': Timestamp.fromDate(uploadedAt),
        'caption': caption,
        'status': status,
        'likesCount': likesCount,
        'reactionsCount': reactionsCount,
        'uploaderName': uploaderName,
      };

  PhotoModel copyWith({String? status, int? likesCount, int? reactionsCount}) {
    return PhotoModel(
      id: id,
      spaceId: spaceId,
      imageUrl: imageUrl,
      thumbnailUrl: thumbnailUrl,
      uploadedBy: uploadedBy,
      uploadedAt: uploadedAt,
      caption: caption,
      status: status ?? this.status,
      likesCount: likesCount ?? this.likesCount,
      reactionsCount: reactionsCount ?? this.reactionsCount,
      uploaderName: uploaderName,
    );
  }
}
