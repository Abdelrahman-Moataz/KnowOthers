part of 'user_cubit.dart';

abstract class UserState {
  const UserState();
}

class UserInitial extends UserState {}
class UserLoading extends UserState {}

class UserProfileUpdated extends UserState {
  final String profilePicUrl;
  const UserProfileUpdated(this.profilePicUrl);
}

class UserNameUpdated extends UserState {
  final String name;
  const UserNameUpdated(this.name);
}

class LocationSharingChanged extends UserState {
  final bool enabled;
  const LocationSharingChanged(this.enabled);
}

class UserError extends UserState {
  final String message;
  const UserError(this.message);
}
