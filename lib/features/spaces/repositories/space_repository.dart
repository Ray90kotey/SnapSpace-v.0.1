import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import '../models/space_model.dart';
import '../models/member_model.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/helpers.dart';

class SpaceRepository {
  SpaceRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final _uuid = const Uuid();

  CollectionReference get _spaces =>
      _firestore.collection(AppConstants.spacesCollection);

  Future<SpaceModel> createSpace({
    required String name,
    String? description,
    File? coverImage,
    required DateTime eventDate,
    required String location,
    required bool approvalRequired,
    required String joinMode,
    required String hostId,
  }) async {
    final spaceId = _uuid.v4();
    final joinCode = AppHelpers.generateJoinCode();
    String? coverImageUrl;

    if (coverImage != null) {
      final ref = _storage
          .ref()
          .child(AppConstants.coverImagesPath)
          .child('$spaceId.jpg');
      await ref.putFile(coverImage);
      coverImageUrl = await ref.getDownloadURL();
    }

    final space = SpaceModel(
      id: spaceId,
      name: name,
      description: description,
      coverImageUrl: coverImageUrl,
      eventDate: eventDate,
      location: location,
      joinCode: joinCode,
      qrData: 'snapspace://join/$joinCode',
      hostId: hostId,
      approvalRequired: approvalRequired,
      joinMode: joinMode,
      createdAt: DateTime.now(),
    );

    final batch = _firestore.batch();

    batch.set(_spaces.doc(spaceId), space.toMap());

    batch.set(
      _spaces
          .doc(spaceId)
          .collection(AppConstants.membersCollection)
          .doc(hostId),
      MemberModel(
        userId: hostId,
        role: AppConstants.roleHost,
        joinedAt: DateTime.now(),
        status: AppConstants.statusActive,
      ).toMap(),
    );

    await batch.commit();
    return space;
  }

  Stream<List<SpaceModel>> watchUserSpaces(String userId) {
    return _firestore
        .collectionGroup(AppConstants.membersCollection)
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: AppConstants.statusActive)
        .snapshots()
        .asyncMap((memberSnap) async {
      final spaceIds = memberSnap.docs.map((d) => d.reference.parent.parent!.id).toList();
      if (spaceIds.isEmpty) return <SpaceModel>[];

      final futures = spaceIds.map((id) => _spaces.doc(id).get());
      final docs = await Future.wait(futures);
      return docs
          .where((d) => d.exists)
          .map((d) => SpaceModel.fromDoc(d))
          .toList()
        ..sort((a, b) => b.eventDate.compareTo(a.eventDate));
    });
  }

  Future<SpaceModel?> findByJoinCode(String code) async {
    final query = await _spaces
        .where('joinCode', isEqualTo: code.toUpperCase())
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    return SpaceModel.fromDoc(query.docs.first);
  }

  Future<MemberModel?> getMembership(String spaceId, String userId) async {
    final doc = await _spaces
        .doc(spaceId)
        .collection(AppConstants.membersCollection)
        .doc(userId)
        .get();
    if (!doc.exists) return null;
    return MemberModel.fromDoc(doc);
  }

  Future<void> joinSpace({
    required String spaceId,
    required String userId,
    required String role,
    required String status,
  }) async {
    await _spaces
        .doc(spaceId)
        .collection(AppConstants.membersCollection)
        .doc(userId)
        .set(MemberModel(
          userId: userId,
          role: role,
          joinedAt: DateTime.now(),
          status: status,
        ).toMap());
  }

  Future<void> updateMemberStatus(
      String spaceId, String userId, String status) async {
    await _spaces
        .doc(spaceId)
        .collection(AppConstants.membersCollection)
        .doc(userId)
        .update({'status': status});
  }

  Future<void> removeMember(String spaceId, String userId) async {
    await _spaces
        .doc(spaceId)
        .collection(AppConstants.membersCollection)
        .doc(userId)
        .delete();
  }

  Stream<List<MemberModel>> watchMembers(String spaceId) {
    return _spaces
        .doc(spaceId)
        .collection(AppConstants.membersCollection)
        .snapshots()
        .map((snap) => snap.docs.map((d) => MemberModel.fromDoc(d)).toList());
  }

  Future<void> updateSpaceSettings(
      String spaceId, Map<String, dynamic> updates) async {
    await _spaces.doc(spaceId).update(updates);
  }

  Future<void> closeSpace(String spaceId) async {
    await _spaces.doc(spaceId).update({'isClosed': true});
  }

  Future<void> reopenSpace(String spaceId) async {
    await _spaces.doc(spaceId).update({'isClosed': false});
  }

  Future<SpaceModel?> getSpace(String spaceId) async {
    final doc = await _spaces.doc(spaceId).get();
    if (!doc.exists) return null;
    return SpaceModel.fromDoc(doc);
  }

  Stream<SpaceModel?> watchSpace(String spaceId) {
    return _spaces
        .doc(spaceId)
        .snapshots()
        .map((doc) => doc.exists ? SpaceModel.fromDoc(doc) : null);
  }
}
