
import 'package:cloud_firestore/cloud_firestore.dart';
import 'models/movie.dart';

class MovieService {
  final CollectionReference _moviesCollection =
  FirebaseFirestore.instance.collection('movies');

  /// Fetches all movies once (non-real-time)
  Future<List<Movie>> fetchMovies() async {
    try {
      QuerySnapshot snapshot = await _moviesCollection.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Movie.fromMap(doc.id, data);
      }).toList();
    } catch (e) {
      print('Error fetching movies: $e');
      return [];
    }
  }

  /// Optional: Fetches movies with real-time updates (stream)
  Stream<List<Movie>> streamMovies() {
    return _moviesCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Movie.fromMap(doc.id, data);
      }).toList();
    });
  }
}
