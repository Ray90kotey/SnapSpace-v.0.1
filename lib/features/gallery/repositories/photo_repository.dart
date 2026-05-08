import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import '../models/photo_model.dart';
import '../models/reaction_model.dart';
import '../../../core/constants/app_constants.dart';

class PhotoRepository {
  PhotoRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final _uuid = const Uuid();

  CollectionReference _photos(String spaceId) => _firestore
      .collection(AppConstants.spacesCollection)
      .doc(spaceId)
      .collection(AppConstants.photosCollection);

  CollectionReference _reactions(String spaceId, String photoId) =>
      _photos(spaceId).doc(photoId).collection(AppConstants.reactionsCollection);

  Future<PhotoModel> uploadPhoto({
    required File file,
    required String spaceId,
    required String uploadedBy,
    required String uploaderName,
    required bool approvalRequired,
    String? caption,
  }) async {
    final photoId = _uuid.v4();
    final ref = _storage
        .ref()
        .child(AppConstants.spacePhotosPath)
        .child(spaceId)
        .child('$photoId.jpg');

    await ref.putFile(file);
    final imageUrl = await ref.getDownloadURL();

    final photo = PhotoModel(
      id: photoId,
      spaceId: spaceId,
      imageUrl: imageUrl,
      uploadedBy: uploadedBy,
      uploadedAt: DateTime.now(),
      caption: caption,
      status: approvalRequired
          ? AppConstants.photoPending
          : AppConstants.photoApproved,
      uploaderName: uploaderName,
    );

    await _photos(spaceId).doc(photoId).set(photo.toMap());
    return photo;
  }

  Stream<List<PhotoModel>> watchApprovedPhotos(String spaceId) {
    return _photos(spaceId)
        .where('status', isEqualTo: AppConstants.photoApproved)
        .orderBy('uploadedAt', descending: true)
        .limit(AppConstants.galleryPageSize)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => PhotoModel.fromDoc(d, spaceId))
            .toList());
  }

  Stream<List<PhotoModel>> watchAllPhotos(String spaceId) {
    return _photos(spaceId)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => PhotoModel.fromDoc(d, spaceId))
            .toList());
  }

  Stream<List<PhotoModel>> watchPendingPhotos(String spaceId) {
    return _photos(spaceId)
        .where('status', isEqualTo: AppConstants.photoPending)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => PhotoModel.fromDoc(d, spaceId))
            .toList());
  }

  Future<void> updatePhotoStatus(
      String spaceId, String photoId, String status) async {
    await _photos(spaceId).doc(photoId).update({'status': status});
  }

  Future<void> deletePhoto(String spaceId, String photoId,
      {String? imageUrl}) async {
    final batch = _firestore.batch();
    batch.delete(_photos(spaceId).doc(photoId));

    final reactionsSnap = await _reactions(spaceId, photoId).get();
    for (final doc in reactionsSnap.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();

    if (imageUrl != null) {
      try {
        await _storage.refFromURL(imageUrl).delete();
      } catch (_) {}
    }
  }

  Future<ReactionModel?> getUserReaction(
      String spaceId, String photoId, String userId) async {
    final doc = await _reactions(spaceId, photoId).doc(userId).get();
    if (!doc.exists) return null;
    return ReactionModel.fromDoc(doc);
  }

  Future<void> setReaction({
    required String spaceId,
    required String photoId,
    required String userId,
    required String type,
    ReactionModel? existing,
  }) async {
    final batch = _firestore.batch();
    final reactionRef = _reactions(spaceId, photoId).doc(userId);
    final photoRef = _photos(spaceId).doc(photoId);

    batch.set(
      reactionRef,
      ReactionModel(
        userId: userId,
        type: type,
        reactedAt: DateTime.now(),
      ).toMap(),
    );

    if (existing == null) {
      batch.update(photoRef, {
        'reactionsCount': FieldValue.increment(1),
        if (type == AppConstants.reactionLike)
          'likesCount': FieldValue.increment(1),
      });
    } else if (existing.type != type) {
      final updates = <String, dynamic>{};
      if (existing.type == AppConstants.reactionLike) {
        updates['likesCount'] = FieldValue.increment(-1);
      }
      if (type == AppConstants.reactionLike) {
        updates['likesCount'] = FieldValue.increment(1);
      }
      batch.update(photoRef, updates);
    }

    await batch.commit();
  }

  Future<void> removeReaction({
    required String spaceId,
    required String photoId,
    required String userId,
    required String existingType,
  }) async {
    final batch = _firestore.batch();
    batch.delete(_reactions(spaceId, photoId).doc(userId));
    batch.update(_photos(spaceId).doc(photoId), {
      'reactionsCount': FieldValue.increment(-1),
      if (existingType == AppConstants.reactionLike)
        'likesCount': FieldValue.increment(-1),
    });
    await batch.commit();
  }

  Future<List<String>> getAllApprovedPhotoUrls(String spaceId) async {
    final snap = await _photos(spaceId)
        .where('status', isEqualTo: AppConstants.photoApproved)
        .get();
    return snap.docs
        .map((d) => (d.data() as Map<String, dynamic>)['imageUrl'] as String)
        .where((url) => url.isNotEmpty)
        .toList();
  }
}
