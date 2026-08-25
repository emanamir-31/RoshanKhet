import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import 'CreatePostScreen.dart';
import 'PostDetailsScreen.dart';

class ForumsScreen extends StatelessWidget {
  const ForumsScreen({super.key});

  final _mockPosts = const [
    {'author': 'Ahmed Khan', 'expert': false, 'time': '2h ago', 'text': 'Anyone else seeing rust on their wheat this season? Started on lower leaves.', 'likes': 12, 'comments': 4},
    {'author': 'Dr. Sana Malik', 'expert': true, 'time': '5h ago', 'text': 'Reminder: apply fungicide before flowering stage for best rust protection this month.', 'likes': 34, 'comments': 9},
    {'author': 'Bilal Traders', 'expert': false, 'time': '1d ago', 'text': 'Selling quality DAP fertilizer at competitive rates in Faisalabad region.', 'likes': 6, 'comments': 2},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Community'),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () {}),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _mockPosts.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final post = _mockPosts[i];
          return GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)),
            ),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(radius: 16, backgroundColor: AppColors.primaryLight,
                          child: Icon(Icons.person, size: 18, color: AppColors.primary)),
                      const SizedBox(width: 8),
                      Text(post['author'] as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      if (post['expert'] == true) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(6)),
                          child: const Text('Expert', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ],
                      const Spacer(),
                      Text(post['time'] as String, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(post['text'] as String, style: const TextStyle(fontSize: 13, height: 1.4)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.favorite_border, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text('${post['likes']}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(width: 16),
                      const Icon(Icons.chat_bubble_outline, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text('${post['comments']}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CreatePostScreen()),
        ),
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
  }
}