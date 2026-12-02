import 'package:firebase_auth/firebase_auth.dart';

/// Serviço responsável pelo gerenciamento de autenticação com o Firebase.
class AuthService {
  final FirebaseAuth _auth;

  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  /// Retorna o usuário atualmente autenticado ou null se deslogado.
  User? get currentUser => _auth.currentUser;

  /// Stream que notifica mudanças no estado de autenticação (login/logout).
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Realiza o login do usuário com e-mail e senha.
  Future<UserCredential> signIn(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Ocorreu um erro ao entrar. Tente novamente mais tarde.');
    }
  }

  /// Cria uma nova conta de usuário com e-mail e senha.
  Future<UserCredential> signUp(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Ocorreu um erro ao criar a conta. Tente novamente mais tarde.');
    }
  }

  /// Desconecta o usuário atual.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Converte os códigos de erro do FirebaseAuth em mensagens claras em português.
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-mail ou senha incorretos.';
      case 'email-already-in-use':
        return 'Este e-mail já está em uso por outra conta.';
      case 'invalid-email':
        return 'O endereço de e-mail informado é inválido.';
      case 'weak-password':
        return 'A senha deve ter no mínimo 6 caracteres.';
      case 'user-disabled':
        return 'Esta conta de usuário foi desativada.';
      case 'too-many-requests':
        return 'Muitas tentativas sem sucesso. Aguarde um momento e tente novamente.';
      case 'network-request-failed':
        return 'Falha na conexão de rede. Verifique sua conexão com a internet.';
      case 'operation-not-allowed':
        return 'O login por e-mail e senha não está ativado no Firebase Console.';
      default:
        return e.message ?? 'Falha na autenticação (Código: ${e.code}).';
    }
  }
}
