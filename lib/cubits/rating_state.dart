part of 'rating_cubit.dart';

abstract class RatingState {
  const RatingState();
}

class RatingInitial extends RatingState {}

class RatingLoading extends RatingState {}

class MyRatingLoaded extends RatingState {
  final Map<String, double> existing;
  final List<String> tags;
  const MyRatingLoaded(this.existing, [this.tags = const []]);
}

class RatingSubmitted extends RatingState {}

class MyAveragesLoaded extends RatingState {
  final double overall;
  final int count;
  final Map<String, double> categoryAvg;
  const MyAveragesLoaded({
    required this.overall,
    required this.count,
    required this.categoryAvg,
  });
}

class RatingError extends RatingState {
  final String message;
  const RatingError(this.message);
}
