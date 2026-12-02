part of 'discovery_cubit.dart';

abstract class DiscoveryState {
  const DiscoveryState();
}

class DiscoveryInitial extends DiscoveryState {}

class DiscoveryLoading extends DiscoveryState {}

class DiscoveryLoaded extends DiscoveryState {
  final List<NearbyUser> people;
  final int radiusIndex;
  final String radiusLabelText;
  final bool myLocationOn;
  final bool canExpand;
  final String? nextRadiusLabel;

  const DiscoveryLoaded({
    required this.people,
    required this.radiusIndex,
    required this.radiusLabelText,
    required this.myLocationOn,
    required this.canExpand,
    this.nextRadiusLabel,
  });
}

class DiscoveryError extends DiscoveryState {
  final String message;
  const DiscoveryError(this.message);
}
