import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Serviço responsável pelo salvamento, consulta e exclusão do histórico
/// de conversões de cada usuário no Cloud Firestore.
class FirestoreService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Retorna o UID do usuário atualmente autenticado.
  String? get _currentUserId => _auth.currentUser?.uid;

  /// Referência para a subcoleção de conversões do usuário: `users/{uid}/conversions`
  CollectionReference<Map<String, dynamic>> _userConversionsRef(String uid) {
    return _firestore.collection('users').doc(uid).collection('conversions');
  }

  /// Salva uma nova conversão realizada pelo usuário logado no Cloud Firestore.
  Future<void> saveConversion({
    required String fromCurrency,
    required String toCurrency,
    required double amount,
    required double rate,
    required double convertedAmount,
  }) async {
    final uid = _currentUserId;
    if (uid == null) {
      throw Exception('Você precisa estar autenticado para salvar no histórico.');
    }

    try {
      await _userConversionsRef(uid).add({
        'fromCurrency': fromCurrency,
        'toCurrency': toCurrency,
        'amount': amount,
        'rate': rate,
        'convertedAmount': convertedAmount,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Falha ao salvar conversão no Firestore: $e');
    }
  }

  /// Retorna um Stream em tempo real com todas as conversões do usuário logado,
  /// ordenadas pela data de criação em ordem decrescente (mais recentes primeiro).
  Stream<QuerySnapshot<Map<String, dynamic>>> getConversionsStream() {
    final uid = _currentUserId;
    if (uid == null) {
      return const Stream.empty();
    }

    return _userConversionsRef(uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  /// Exclui uma conversão do histórico pelo ID do documento.
  Future<void> deleteConversion(String docId) async {
    final uid = _currentUserId;
    if (uid == null) return;

    try {
      await _userConversionsRef(uid).doc(docId).delete();
    } catch (e) {
      throw Exception('Falha ao excluir conversão: $e');
    }
  }
}
