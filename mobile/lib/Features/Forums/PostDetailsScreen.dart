import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';

class PostDetailScreen extends StatelessWidget {
  final Map<String, dynamic> post;
  const PostDetailScreen({super.key, required this.post});

  final _mockComments = const [
    {'author': 'Zainab Farms', 'text': 'Same here, applied propiconazole yesterday.'},
    {'author': 'Noor Farms', 'text': 'Which brand of fungicide worked best for you?'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Post'),
        actions: [
          IconButton(icon: const Icon(Icons.flag_outlined), onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    const CircleAvatar(radius: 18, backgroundColor: AppColors.primaryLight,
                        child: Icon(Icons.person, color: AppColors.primary)),
                    const SizedBox(width: 10),
                    Text(post['author'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(post['text'] as String, style: const TextStyle(fontSize: 14, height: 1.5)),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 10),
                const Text('Comments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 10),
                ..._mockComments.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleAvatar(radius: 14, backgroundColor: AppColors.primaryLight,
                          child: Icon(Icons.person, size: 16, color: AppColors.primary)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c['author']!, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                            Text(c['text']!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Write a comment...',
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: IconButton(icon: const Icon(Icons.send, color: Colors.white, size: 18), onPressed: () {}),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}