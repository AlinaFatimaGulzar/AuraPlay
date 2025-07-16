import 'package:flutter/material.dart';

class EmojiPickerWidget extends StatelessWidget {
  final void Function(String) onEmojiSelected;

  const EmojiPickerWidget({super.key, required this.onEmojiSelected});

  final List<String> emojis = const [
    "😀", "😂", "😍", "😭", "😡", "👍", "❤️", "🔥", "🎉", "🥳"
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: emojis.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () => onEmojiSelected(emojis[index]),
            child: Text(
              emojis[index],
              style: const TextStyle(fontSize: 28),
            ),
          );
        },
      ),
    );
  }
}
