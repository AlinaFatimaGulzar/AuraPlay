class VideoModel {
  final String title;
  final String thumbnailUrl;
  final String videoUrl;
  final String description;

  VideoModel({
    required this.title,
    required this.thumbnailUrl,
    required this.videoUrl,
    required this.description,
  });

  factory VideoModel.fromMap(Map<String, dynamic> map) {
    return VideoModel(
      title: map['title'],
      thumbnailUrl: map['thumbnailUrl'],
      videoUrl: map['videoUrl'],
      description: map['description'],
    );
  }
}
