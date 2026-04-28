import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  ChatService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore,
        _auth = auth;

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get auth => _auth ?? FirebaseAuth.instance;

  String conversationIdFor(String firstUserId, String secondUserId) {
    final ids = [firstUserId, secondUserId]..sort();
    return ids.join('_');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> messagesStream(
    String otherUserId,
  ) {
    final currentUser = auth.currentUser;
    if (currentUser == null) {
      return const Stream.empty();
    }

    return firestore
        .collection('conversations')
        .doc(conversationIdFor(currentUser.uid, otherUserId))
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> sendMessage({
    required String receiverId,
    required String text,
  }) async {
    final currentUser = auth.currentUser;
    final cleanText = text.trim();
    if (currentUser == null || cleanText.isEmpty) {
      return;
    }

    final conversationId = conversationIdFor(currentUser.uid, receiverId);
    final conversationRef =
        firestore.collection('conversations').doc(conversationId);

    await conversationRef.set({
      'id': conversationId,
      'participants': [currentUser.uid, receiverId],
      'lastMessage': cleanText,
      'lastSenderId': currentUser.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await conversationRef.collection('messages').add({
      'senderId': currentUser.uid,
      'receiverId': receiverId,
      'text': cleanText,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
