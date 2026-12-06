import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Network/CommunityService.dart';
import 'CreatePostScreen.dart';
import 'PostDetailsScreen.dart';

class ForumsScreen extends StatefulWidget {
  const ForumsScreen({super.key});

  @override
  State<ForumsScreen> createState() => _ForumsScreenState();
}

class _ForumsScreenState extends State<ForumsScreen> {
  List<dynamic> _posts = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await CommunityService().getPosts();
      if (!mounted) return;
      setState(() { _posts = data; _isLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = InputValidators.apiError(e); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Community', 'کمیونٹی')),
        actions: const [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 12),
            child: Center(child: LanguageToggleButton(compact: true)),
          ),
        ],
      ),
      body: _isLoading
          ? const AppLoader()
          : _error != null
          ? AppErrorState(message: _error!, onRetry: _load)
          : _posts.isEmpty
          ? AppEmptyState(
              icon: Icons.forum_outlined,
              title: context.l10n('No posts yet', 'ابھی کوئی پوسٹ نہیں ہے'),
              message: context.l10n('Be the first to share something!', 'کچھ شیئر کرنے والے پہلے فرد بنیں!'),
            )
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _posts.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final post = _posts[i];
            return GestureDetector(
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)),
                );
                _load();
              },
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
                        Text(
                          context.l10n('Community Member', 'کمیونٹی ممبر'),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const Spacer(),
                        if (post['topic'] != null && post['topic'].toString().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                            child: Text(post['topic'], style: const TextStyle(fontSize: 10, color: AppColors.primary)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(post['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(post['content'] ?? '', style: const TextStyle(fontSize: 13, height: 1.4),
                        maxLines: 3, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.favorite_border, size: 16, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text('${post['like_count'] ?? 0}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(width: 16),
                        const Icon(Icons.chat_bubble_outline, size: 16, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text('${post['comment_count'] ?? 0}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () async {
          final posted = await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreatePostScreen()),
          );
          if (posted == true) _load();
        },
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
  }
}