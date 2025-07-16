class Movie {
  final String id;
  final String title;
  final String description;
  final String thumbnail;
  final String videoUrl;

  Movie({
    required this.id,
    required this.title,
    required this.description,
    required this.thumbnail,
    required this.videoUrl,
  });

  // Factory constructor to create a Movie from a map
  factory Movie.fromMap(String id, Map<String, dynamic> data) {
    return Movie(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      thumbnail: data['thumbnail'] ?? '',
      videoUrl: data['videoUrl'] ?? '',
    );
  }

  // Optional: Convert Movie to Map (for uploading to Firestore)
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'thumbnail': thumbnail,
      'videoUrl': videoUrl,
    };
  }
}
