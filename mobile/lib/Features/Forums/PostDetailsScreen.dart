import 'package:flutter/material.dart';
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
  final _commentController = TextEditingController();
  late bool _isLiked = widget.post['is_liked'] == true;
  bool _sending = false, _liking = false;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  Future<void> _loadComments() async {
    try {
      final data = await CommunityService().getComments(widget.post['public_id']);
      if (!mounted) return;
      setState(() { _comments = data; _isLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _sendComment() async {
    if (_sending || _commentController.text.trim().isEmpty) return;
    final text = _commentController.text.trim();
    setState(() => _sending = true);
    try {
      await CommunityService().addComment(widget.post['public_id'], text);
      if (!mounted) return;
      if (_commentController.text.trim() == text) _commentController.clear();
      await _loadComments();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Comment failed. Your text has been kept for retry.')));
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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not update like. Please retry.')));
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
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Post')),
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
                    const Text('Community Member', style: TextStyle(fontWeight: FontWeight.bold)),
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
                const Text('Comments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 10),
                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (_comments.isEmpty)
                  const Text('No comments yet.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12))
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