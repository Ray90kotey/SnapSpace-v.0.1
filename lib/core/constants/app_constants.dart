class AppConstants {
  AppConstants._();

  static const String appName = 'SnapSpace';

  // Firestore collections
  static const String usersCollection = 'users';
  static const String spacesCollection = 'spaces';
  static const String membersCollection = 'members';
  static const String photosCollection = 'photos';
  static const String reactionsCollection = 'reactions';

  // Storage paths
  static const String coverImagesPath = 'cover_images';
  static const String spacePhotosPath = 'space_photos';
  static const String profilePhotosPath = 'profile_photos';

  // Join modes
  static const String joinModeOpen = 'open';
  static const String joinModeRequest = 'request';
  static const String joinModeInviteOnly = 'inviteOnly';

  // Member roles
  static const String roleHost = 'host';
  static const String roleAdmin = 'admin';
  static const String roleMember = 'member';

  // Member status
  static const String statusActive = 'active';
  static const String statusPending = 'pending';
  static const String statusRemoved = 'removed';

  // Photo status
  static const String photoApproved = 'approved';
  static const String photoPending = 'pending';
  static const String photoRejected = 'rejected';

  // Reaction types
  static const String reactionLike = 'like';
  static const String reactionLove = 'love';
  static const String reactionFire = 'fire';

  // Join code length
  static const int joinCodeLength = 6;

  // Pagination
  static const int galleryPageSize = 20;
}
