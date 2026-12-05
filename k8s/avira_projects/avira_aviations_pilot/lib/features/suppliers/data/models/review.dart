class Review {
  final String id;
  final String supplierId;
  final String author;
  final double rating;
  final String comment;
  final String timeAgo;

  const Review({
    required this.id,
    required this.supplierId,
    required this.author,
    required this.rating,
    required this.comment,
    required this.timeAgo,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'] as String,
      supplierId: json['supplierId'] as String,
      author: json['author'] as String,
      rating: (json['rating'] as num).toDouble(),
      comment: json['comment'] as String,
      timeAgo: json['timeAgo'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'supplierId': supplierId,
      'author': author,
      'rating': rating,
      'comment': comment,
      'timeAgo': timeAgo,
    };
  }

  String get authorInitials {
    final parts = author.split(' ');
    if (parts.length == 1) {
      return parts.first.isNotEmpty ? parts.first[0].toUpperCase() : 'U';
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
