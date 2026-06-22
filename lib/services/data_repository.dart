import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/config/app_config.dart';
import '../models/community_model.dart';
import '../models/document_model.dart';
import '../models/knowledge_map_model.dart';
import '../models/quiz_result_model.dart';

/// Uygulama verisi deposu (içerik, bilgi haritaları, quiz sonuçları, topluluk).
///
/// Demo modda bellek-içi çalışır ve örnek verilerle başlar. Firebase'e
/// geçişte bu sınıfın metotları Firestore çağrılarıyla eşlenmiştir.
class DataRepository {
  DataRepository() {
    if (AppConfig.useFirebase) {
      _initFirestore();
    } else {
      _seed();
    }
  }

  static const _uuid = Uuid();

  final List<StudyDocument> _documents = [];
  final Map<String, KnowledgeMap> _maps = {}; // documentId -> map
  final List<QuizResult> _results = [];
  final List<CommunityPost> _posts = [];
  final Map<String, List<ChatMessage>> _chats = {}; // peerId -> messages
  final Map<String, List<PostComment>> _comments = {}; // postId -> comments

  StreamSubscription? _docsSub;
  StreamSubscription? _resultsSub;
  StreamSubscription? _postsSub;
  StreamSubscription? _mapsSub;

  final _docsController = StreamController<List<StudyDocument>>.broadcast();
  final _resultsController = StreamController<List<QuizResult>>.broadcast();
  final _postsController = StreamController<List<CommunityPost>>.broadcast();

  // NOT: broadcast stream son değeri yeni abonelere TEKRAR OYNATMAZ. Firestore
  // ilk anlık görüntüsü, ekran (ör. Topluluk) henüz açılmadan yayınlanabilir;
  // bu durumda geç abone olan ekran veriyi kaçırır ve boş görünür. Aşağıdaki
  // async* sarmalayıcılar her yeni aboneye önce mevcut anlık görüntüyü verir,
  // ardından canlı güncellemeleri iletir.
  Stream<List<StudyDocument>> get documents async* {
    yield documentsSnapshot;
    yield* _docsController.stream;
  }

  Stream<List<QuizResult>> get results async* {
    yield resultsSnapshot;
    yield* _resultsController.stream;
  }

  Stream<List<CommunityPost>> get posts async* {
    yield postsSnapshot;
    yield* _postsController.stream;
  }

  List<StudyDocument> get documentsSnapshot => List.unmodifiable(_documents);
  List<QuizResult> get resultsSnapshot => List.unmodifiable(_results);
  List<CommunityPost> get postsSnapshot => List.unmodifiable(_posts);

  void _initFirestore() {
    // Topluluk gönderilerini dinle
    _postsSub = FirebaseFirestore.instance
        .collection('community_posts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      _posts.clear();
      for (final doc in snapshot.docs) {
        try {
          _posts.add(CommunityPost.fromMap(doc.data()));
        } catch (_) {}
      }
      _emitPosts();
    });

    // Kullanıcıya özel verileri dinle
    fb.FirebaseAuth.instance.authStateChanges().listen((user) {
      _docsSub?.cancel();
      _resultsSub?.cancel();
      _mapsSub?.cancel();

      if (user != null) {
        // Belgeleri dinle
        _docsSub = FirebaseFirestore.instance
            .collection('documents')
            .where('userId', isEqualTo: user.uid)
            .snapshots()
            .listen((snapshot) {
          _documents.clear();
          for (final doc in snapshot.docs) {
            try {
              _documents.add(StudyDocument.fromMap(doc.data()));
            } catch (_) {}
          }
          _documents.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          _emitDocs();
        });

        // Quiz sonuçlarını dinle
        _resultsSub = FirebaseFirestore.instance
            .collection('quiz_results')
            .where('userId', isEqualTo: user.uid)
            .snapshots()
            .listen((snapshot) {
          _results.clear();
          for (final doc in snapshot.docs) {
            try {
              _results.add(QuizResult.fromMap(doc.data()));
            } catch (_) {}
          }
          _results.sort((a, b) => b.takenAt.compareTo(a.takenAt));
          _emitResults();
        });

        // Bilgi haritalarını dinle (yalnızca bu kullanıcınınkiler)
        _mapsSub = FirebaseFirestore.instance
            .collection('knowledge_maps')
            .where('userId', isEqualTo: user.uid)
            .snapshots()
            .listen((snapshot) {
          _maps.clear();
          for (final doc in snapshot.docs) {
            try {
              final map = KnowledgeMap.fromMap(doc.data());
              _maps[map.documentId] = map;
            } catch (_) {}
          }
        });
      } else {
        _documents.clear();
        _results.clear();
        _maps.clear();
        _emitDocs();
        _emitResults();
      }
    });
  }

  void dispose() {
    _docsSub?.cancel();
    _resultsSub?.cancel();
    _postsSub?.cancel();
    _mapsSub?.cancel();
    for (final controller in _chatControllers.values) {
      controller.close();
    }
    for (final controller in _commentControllers.values) {
      controller.close();
    }
  }

  // ---- Firestore yazma yardımcıları -----------------------------------------
  // Tek bir Firestore dökümanı en fazla ~1 MiB olabilir. Büyük metin alanlarını
  // (ör. PDF'ten çıkarılan tüm metin) güvenli bir sınıra kırparak yazmanın
  // sessizce başarısız olmasını engelleriz.
  static const int _maxFieldChars = 800000;

  Map<String, dynamic> _capLargeFields(Map<String, dynamic> data) {
    return data.map((key, value) {
      if (value is String && value.length > _maxFieldChars) {
        return MapEntry(key, value.substring(0, _maxFieldChars));
      }
      return MapEntry(key, value);
    });
  }

  /// Dökümanı tamamen yazar (hata yakalamalı). [cap] true ise büyük alanları kırpar.
  void _setDoc(
    String collection,
    String id,
    Map<String, dynamic> data, {
    bool cap = false,
  }) {
    FirebaseFirestore.instance
        .collection(collection)
        .doc(id)
        .set(cap ? _capLargeFields(data) : data)
        .catchError((Object e) =>
            debugPrint('Firestore yazma hatası ($collection/$id): $e'));
  }

  /// Dökümanı kısmi günceller (merge) — sadece verilen alanları değiştirir.
  void _mergeDoc(String collection, String id, Map<String, dynamic> data) {
    FirebaseFirestore.instance
        .collection(collection)
        .doc(id)
        .set(data, SetOptions(merge: true))
        .catchError((Object e) =>
            debugPrint('Firestore güncelleme hatası ($collection/$id): $e'));
  }

  // ---- Belgeler -------------------------------------------------------------
  StudyDocument addDocument({
    required String userId,
    required String title,
    required DocType type,
    String? extractedText,
  }) {
    final doc = StudyDocument(
      id: _uuid.v4(),
      userId: userId,
      title: title,
      type: type,
      extractedText: extractedText,
      status: AnalysisStatus.pending,
      createdAt: DateTime.now(),
    );
    _documents.insert(0, doc);
    _emitDocs();
    if (AppConfig.useFirebase) {
      _setDoc('documents', doc.id, doc.toMap(), cap: true);
    }
    return doc;
  }

  void updateDocument(StudyDocument doc) {
    final i = _documents.indexWhere((d) => d.id == doc.id);
    if (i != -1) _documents[i] = doc;
    _emitDocs();
    if (AppConfig.useFirebase) {
      _setDoc('documents', doc.id, doc.toMap(), cap: true);
    }
  }

  StudyDocument? documentById(String id) {
    for (final d in _documents) {
      if (d.id == id) return d;
    }
    return null;
  }

  // ---- Bilgi haritaları -----------------------------------------------------
  void saveKnowledgeMap(KnowledgeMap map) {
    _maps[map.documentId] = map;
    if (AppConfig.useFirebase) {
      final uid = fb.FirebaseAuth.instance.currentUser?.uid ?? 'demo';
      // userId, bilgi haritalarını kullanıcıya göre filtrelemek için eklenir.
      _setDoc(
        'knowledge_maps',
        map.documentId,
        {...map.toMap(), 'userId': uid},
        cap: true,
      );
    }
  }

  KnowledgeMap? mapForDocument(String documentId) => _maps[documentId];

  List<KnowledgeMap> get allMaps => _maps.values.toList();

  // ---- Quiz sonuçları -------------------------------------------------------
  void addResult(QuizResult result) {
    _results.insert(0, result);
    _emitResults();
    if (AppConfig.useFirebase) {
      _setDoc('quiz_results', result.id, result.toMap());
    }
  }

  /// Tüm sonuçlar üzerinden konu bazlı toplam başarı (eksik analiz için).
  Map<String, TopicScore> aggregateTopicScores() {
    final agg = <String, TopicScore>{};
    for (final r in _results) {
      r.topicScores.forEach((topic, score) {
        final cur = agg[topic] ?? const TopicScore(correct: 0, total: 0);
        agg[topic] = TopicScore(
          correct: cur.correct + score.correct,
          total: cur.total + score.total,
        );
      });
    }
    return agg;
  }

  // ---- Topluluk -------------------------------------------------------------
  CommunityPost addPost({
    required String authorId,
    required String authorName,
    required String content,
    String? tag,
  }) {
    final post = CommunityPost(
      id: _uuid.v4(),
      authorId: authorId,
      authorName: authorName,
      content: content,
      tag: tag,
      createdAt: DateTime.now(),
    );
    _posts.insert(0, post);
    _emitPosts();
    if (AppConfig.useFirebase) {
      _setDoc('community_posts', post.id, post.toMap());
    }
    return post;
  }

  /// Gönderiyi beğenir/beğeniyi geri alır. likedBy çift beğeniyi engeller.
  void toggleLike(String postId, String userId) {
    final i = _posts.indexWhere((p) => p.id == postId);
    if (i == -1) return;
    final post = _posts[i];
    final likedBy = List<String>.from(post.likedBy);
    if (likedBy.contains(userId)) {
      likedBy.remove(userId);
    } else {
      likedBy.add(userId);
    }
    final updated = post.copyWith(likedBy: likedBy, likeCount: likedBy.length);
    _posts[i] = updated;
    _emitPosts();
    if (AppConfig.useFirebase) {
      _mergeDoc('community_posts', postId, {
        'likeCount': updated.likeCount,
        'likedBy': updated.likedBy,
      });
    }
  }

  // ---- Yorumlar -------------------------------------------------------------
  final Map<String, StreamController<List<PostComment>>> _commentControllers =
      {};

  Stream<List<PostComment>> commentsStream(String postId) {
    if (AppConfig.useFirebase) {
      return FirebaseFirestore.instance
          .collection('community_posts')
          .doc(postId)
          .collection('comments')
          .orderBy('createdAt', descending: false)
          .snapshots()
          .map((s) =>
              s.docs.map((d) => PostComment.fromMap(d.data())).toList());
    }
    final controller = _commentControllers.putIfAbsent(
      postId,
      () => StreamController<List<PostComment>>.broadcast(),
    );
    scheduleMicrotask(() {
      controller.add(List.unmodifiable(_comments[postId] ?? const []));
    });
    return controller.stream;
  }

  PostComment addComment({
    required String postId,
    required String authorId,
    required String authorName,
    required String text,
  }) {
    final comment = PostComment(
      id: _uuid.v4(),
      authorId: authorId,
      authorName: authorName,
      text: text,
      createdAt: DateTime.now(),
    );

    // Yerel yorum sayacını anında güncelle.
    final i = _posts.indexWhere((p) => p.id == postId);
    if (i != -1) {
      _posts[i] = _posts[i].copyWith(commentCount: _posts[i].commentCount + 1);
      _emitPosts();
    }

    if (AppConfig.useFirebase) {
      FirebaseFirestore.instance
          .collection('community_posts')
          .doc(postId)
          .collection('comments')
          .doc(comment.id)
          .set(comment.toMap())
          .catchError((Object e) => debugPrint('Yorum yazma hatası: $e'));
      _mergeDoc('community_posts', postId, {
        'commentCount': FieldValue.increment(1),
      });
    } else {
      _comments.putIfAbsent(postId, () => []).add(comment);
      _commentControllers[postId]
          ?.add(List.unmodifiable(_comments[postId] ?? const []));
    }
    return comment;
  }

  // ---- Sohbet ---------------------------------------------------------------
  final Map<String, StreamController<List<ChatMessage>>> _chatControllers = {};

  Stream<List<ChatMessage>> chatStream(String peerId) {
    if (AppConfig.useFirebase) {
      final myId = fb.FirebaseAuth.instance.currentUser?.uid ?? 'demo';
      final roomId = myId.compareTo(peerId) < 0 ? '${myId}_$peerId' : '${peerId}_$myId';
      return FirebaseFirestore.instance
          .collection('chats')
          .doc(roomId)
          .collection('messages')
          .orderBy('sentAt', descending: false)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs.map((doc) => ChatMessage.fromMap(doc.data())).toList();
          });
    } else {
      final controller = _chatControllers.putIfAbsent(
        peerId,
        () => StreamController<List<ChatMessage>>.broadcast(),
      );
      scheduleMicrotask(() {
        controller.add(List.unmodifiable(_chats[peerId] ?? const []));
      });
      return controller.stream;
    }
  }

  List<ChatMessage> chatWith(String peerId) =>
      List.unmodifiable(_chats[peerId] ?? const []);

  ChatMessage sendMessage({
    required String peerId,
    required String senderId,
    required String senderName,
    required String text,
  }) {
    final msg = ChatMessage(
      id: _uuid.v4(),
      senderId: senderId,
      senderName: senderName,
      text: text,
      sentAt: DateTime.now(),
    );

    if (AppConfig.useFirebase) {
      final myId = fb.FirebaseAuth.instance.currentUser?.uid ?? 'demo';
      final roomId = myId.compareTo(peerId) < 0 ? '${myId}_$peerId' : '${peerId}_$myId';
      FirebaseFirestore.instance
          .collection('chats')
          .doc(roomId)
          .collection('messages')
          .doc(msg.id)
          .set(msg.toMap())
          .catchError((Object e) => debugPrint('Sohbet yazma hatası: $e'));
    } else {
      _chats.putIfAbsent(peerId, () => []).add(msg);
      _chatControllers[peerId]?.add(List.unmodifiable(_chats[peerId] ?? const []));
    }
    return msg;
  }

  // ---- Emit -----------------------------------------------------------------
  void _emitDocs() => _docsController.add(documentsSnapshot);
  void _emitResults() => _resultsController.add(resultsSnapshot);
  void _emitPosts() => _postsController.add(postsSnapshot);

  // ---- Örnek veri -----------------------------------------------------------
  void _seed() {
    _posts.addAll([
      CommunityPost(
        id: _uuid.v4(),
        authorId: 'u_ayse',
        authorName: 'Ayşe K.',
        content:
            'Türev konusunda zincir kuralını anlamakta zorlanıyorum. Önerebileceğiniz '
            'pratik bir yöntem var mı?',
        tag: 'Matematik',
        likeCount: 12,
        commentCount: 4,
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      CommunityPost(
        id: _uuid.v4(),
        authorId: 'u_mert',
        authorName: 'Mert D.',
        content:
            'Hücre konusunu Notıq ile analiz ettirdim, çıkan bilgi haritası tam '
            'sınava çalışırken işime yaradı 👍',
        tag: 'Biyoloji',
        likeCount: 23,
        commentCount: 7,
        createdAt: DateTime.now().subtract(const Duration(hours: 6)),
      ),
      CommunityPost(
        id: _uuid.v4(),
        authorId: 'u_zeynep',
        authorName: 'Zeynep A.',
        content: 'Bu akşam fizik (kuvvet-hareket) çalışma grubu kuruyoruz, katılan?',
        tag: 'Fizik',
        likeCount: 8,
        commentCount: 11,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ]);
    _emitPosts();
  }
}
