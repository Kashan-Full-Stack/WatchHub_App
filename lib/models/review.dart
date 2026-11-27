class Review {
  final String id;
  final String watchId;
  final String userName;
  final double rating;
  final String comment;
  final DateTime date;
  int helpfulCount;

  Review({
    required this.id,
    required this.watchId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.date,
    this.helpfulCount = 0,
  });
}
