import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Network/CommunityService.dart';

class PostDetailScreen extends StatefulWidget {
  final Map<String, dynamic> post;
  const PostDetailScreen({super.key, required this.post});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  List<dynamic> _comments = [];
  bool _isLoading = true;
  String? _loadError;
  final _commentController = TextEditingController();
  late bool _isLiked = widget.post['is_liked'] == true;
  bool _sending = false, _liking = false;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  Future<void> _loadComments() async {
    if (!mounted) return;
    setState(() { _isLoading = true; _loadError = null; });
    try {
      final data = await CommunityService().getComments(widget.post['public_id']);
      if (!mounted) return;
      setState(() { _comments = data; _isLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _isLoading = false; _loadError = InputValidators.apiError(e); });
    }
  }

  Future<void> _sendComment() async {
    if (_sending) return;
    final error = InputValidators.requiredText(_commentController.text, max: 5000);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final text = _commentController.text.trim();
    setState(() => _sending = true);
    try {
      await CommunityService().addComment(widget.post['public_id'], text);
      if (!mounted) return;
      if (_commentController.text.trim() == text) _commentController.clear();
      await _loadComments();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n(
                'Comment failed. Your text has been kept for retry.',
                'تبصرہ ناکام ہو گیا۔ دوبارہ کوشش کے لیے آپ کا متن محفوظ ہے۔',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleLike() async {
    if (_liking) return;
    setState(() => _liking = true);
    try {
      if (_isLiked) {
        await CommunityService().unlikePost(widget.post['public_id']);
      } else {
        await CommunityService().likePost(widget.post['public_id']);
      }
      if (mounted) setState(() => _isLiked = !_isLiked);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n(
                'Could not update like. Please retry.',
                'پسند کی حالت تبدیل نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Post', 'پوسٹ')),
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
                    Expanded(
                      child: Text(
                        context.l10n('Community Member', 'کمیونٹی ممبر'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(widget.post['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                Text(widget.post['content'] ?? '', style: const TextStyle(fontSize: 14, height: 1.5)),
                const SizedBox(height: 12),
                IconButton(
                  icon: Icon(_isLiked ? Icons.favorite : Icons.favorite_border,
                      color: _isLiked ? AppColors.error : AppColors.textSecondary),
                  onPressed: _liking ? null : _toggleLike,
                ),
                const Divider(),
                const SizedBox(height: 10),
                Text(
                  context.l10n('Comments', 'تبصرے'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 10),
                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (_loadError != null)
                  TextButton(
                    onPressed: _loadComments,
                    child: Text(
                      context.l10n('$_loadError Tap to retry.', '$_loadError دوبارہ کوشش کے لیے ٹیپ کریں۔'),
                    ),
                  )
                else if (_comments.isEmpty)
                  Text(
                    context.l10n('No comments yet.', 'ابھی کوئی تبصرہ نہیں ہے۔'),
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  )
                else
                  ..._comments.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(radius: 14, backgroundColor: AppColors.primaryLight,
                            child: Icon(Icons.person, size: 16, color: AppColors.primary)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(c['content'] ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
                    controller: _commentController,
                    maxLength: 5000,
                    decoration: InputDecoration(
                      hintText: context.l10n('Write a comment...', 'تبصرہ لکھیں...'),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: IconButton(icon: const Icon(Icons.send, color: Colors.white, size: 18), onPressed: _sending ? null : _sendComment),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}