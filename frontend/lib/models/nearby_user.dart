class NearbyUser {
  final int id;
  final String anonymousHandle;
  final double distanceKm;
  final String? interests;

  NearbyUser({
    required this.id,
    required this.anonymousHandle,
    required this.distanceKm,
    this.interests,
  });
}
