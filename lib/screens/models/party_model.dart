class PartyModel {
  final String partyId;
  final String videoTitle;
  final String videoUrl;
  final String hostId;
  final List<dynamic> participants;
  final bool partyStarted;

  PartyModel({
    required this.partyId,
    required this.videoTitle,
    required this.videoUrl,
    required this.hostId,
    required this.participants,
    required this.partyStarted,
  });

  factory PartyModel.fromMap(String id, Map<String, dynamic> map) {
    return PartyModel(
      partyId: id,
      videoTitle: map['videoTitle'],
      videoUrl: map['videoUrl'],
      hostId: map['hostId'],
      participants: map['participants'] ?? [],
      partyStarted: map['partyStarted'] ?? false,
    );
  }
}
