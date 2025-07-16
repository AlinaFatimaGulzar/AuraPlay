
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'emoji_picker_widget.dart'; // Make sure the import is correct

class ChatInputWidget extends StatefulWidget {
  final String partyId;

  const ChatInputWidget({super.key, required this.partyId});

  @override
  _ChatInputWidgetState createState() => _ChatInputWidgetState();
}

class _ChatInputWidgetState extends State<ChatInputWidget> {
  final _controller = TextEditingController();
  bool _showEmojiPicker = false;

  void _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    await FirebaseFirestore.instance
        .collection('watch_parties')
        .doc(widget.partyId)
        .collection('messages')
        .add({
      'text': _controller.text.trim(),
      'sender': 'User', // Replace with actual user info
      'timestamp': FieldValue.serverTimestamp(),
    });
    _controller.clear();
  }

  void _toggleEmojiPicker() {
    FocusScope.of(context).unfocus();
    setState(() {
      _showEmojiPicker = !_showEmojiPicker;
    });
  }

  void _onEmojiSelected(String emoji) {
    setState(() {
      _controller.text += emoji;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.emoji_emotions),
              onPressed: _toggleEmojiPicker,
            ),
            Expanded(
              child: TextField(
                controller: _controller,
                decoration: const InputDecoration(labelText: 'Send a message...'),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.send),
              onPressed: _sendMessage,
            ),
          ],
        ),
        if (_showEmojiPicker)
          SizedBox(
            height: 250,
            child: EmojiPickerWidget(onEmojiSelected: _onEmojiSelected),
          ),
      ],
    );
  }
}

