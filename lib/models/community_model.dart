/// Topluluk gönderisi (forum/feed).
class CommunityPost {
  final String id;
  final String authorId;
  final String authorName;
  final String content;
  final String? tag; // ders etiketi: Matematik, Fizik...
  final int likeCount;
  final int commentCount;
  final List<String> likedBy; // beğenen kullanıcı id'leri (çift beğeniyi önler)
  final DateTime createdAt;

  const CommunityPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.content,
    this.tag,
    this.likeCount = 0,
    this.commentCount = 0,
    this.likedBy = const [],
    required this.createdAt,
  });

  bool likedByUser(String userId) => likedBy.contains(userId);

  CommunityPost copyWith({
    int? likeCount,
    int? commentCount,
    List<String>? likedBy,
  }) =>
      CommunityPost(
        id: id,
        authorId: authorId,
        authorName: authorName,
        content: content,
        tag: tag,
        likeCount: likeCount ?? this.likeCount,
        commentCount: commentCount ?? this.commentCount,
        likedBy: likedBy ?? this.likedBy,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'authorId': authorId,
        'authorName': authorName,
        'content': content,
        'tag': tag,
        'likeCount': likeCount,
        'commentCount': commentCount,
        'likedBy': likedBy,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CommunityPost.fromMap(Map<String, dynamic> map) => CommunityPost(
        id: map['id'] as String? ?? '',
        authorId: map['authorId'] as String? ?? '',
        authorName: map['authorName'] as String? ?? 'Öğrenci',
        content: map['content'] as String? ?? '',
        tag: map['tag'] as String?,
        likeCount: map['likeCount'] as int? ?? 0,
        commentCount: map['commentCount'] as int? ?? 0,
        likedBy: (map['likedBy'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// Bir gönderiye yapılan yorum.
class PostComment {
  final String id;
  final String authorId;
  final String authorName;
  final String text;
  final DateTime createdAt;

  const PostComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'authorId': authorId,
        'authorName': authorName,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PostComment.fromMap(Map<String, dynamic> map) => PostComment(
        id: map['id'] as String? ?? '',
        authorId: map['authorId'] as String? ?? '',
        authorName: map['authorName'] as String? ?? 'Öğrenci',
        text: map['text'] as String? ?? '',
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// Birebir / sohbet mesajı.
class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime sentAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.sentAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'senderId': senderId,
        'senderName': senderName,
        'text': text,
        'sentAt': sentAt.toIso8601String(),
      };

  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
        id: map['id'] as String? ?? '',
        senderId: map['senderId'] as String? ?? '',
        senderName: map['senderName'] as String? ?? '',
        text: map['text'] as String? ?? '',
        sentAt: DateTime.tryParse(map['sentAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
