import 'package:flutter/material.dart';

class DetailsScreen extends StatelessWidget {
  final String title;
  final String image;

  // Constructor to accept title and image
  DetailsScreen({required this.title, required this.image}) : super();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: Colors.purple),
      body: Center(
        child: Column(
          children: [
            SizedBox(height: 20),
            Image.network(image, height: 250),
            SizedBox(height: 20),
            Text(title, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.pushNamed(context, '/watch');
              },
              child: Text("Watch Now"),
            ),
          ],
        ),
      ),
    );
  }
}
