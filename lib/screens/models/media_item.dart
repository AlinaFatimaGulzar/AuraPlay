class MediaItem {
  final String title;
  final String thumbnailUrl;
  final String videoUrl;
  final String description;

  MediaItem({
    required this.title,
    required this.thumbnailUrl,
    required this.videoUrl,
    required this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'thumbnailUrl': thumbnailUrl,
      'videoUrl': videoUrl,
      'description': description,
    };
  }
}
