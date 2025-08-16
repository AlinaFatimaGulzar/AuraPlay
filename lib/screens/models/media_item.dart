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

  // Convert model to Map (for saving in Firestore)
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'thumbnailUrl': thumbnailUrl,
      'videoUrl': videoUrl,
      'description': description,
    };
  }

  // Factory constructor to safely create MediaItem from Firestore document
  factory MediaItem.fromMap(Map<String, dynamic> map) {
    return MediaItem(
      title: map['title']?.toString() ?? '',
      thumbnailUrl: map['thumbnailUrl']?.toString() ?? '',
      videoUrl: map['videoUrl']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
    );
  }
}
