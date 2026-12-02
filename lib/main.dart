import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const CurrencyConverterApp());
}

/// Widget raiz da aplicação com configuração de Tema Material 3 em Dark Mode.
class CurrencyConverterApp extends StatelessWidget {
  const CurrencyConverterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Conversor de Moedas',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A), // Fundo azul-marinho profundo
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF10B981), // Verde esmeralda
          secondary: Color(0xFF06B6D4), // Ciano
          surface: Color(0xFF1E293B), // Grafite azulado
          error: Color(0xFFEF4444),
          onPrimary: Colors.white,
          onSurface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E293B),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Exibe loading enquanto checa o estado de autenticação inicial
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Color(0xFF0F172A),
              body: Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF10B981),
                ),
              ),
            );
          }

          // Se o usuário estiver autenticado, direciona para HomeScreen
          if (snapshot.hasData) {
            return const HomeScreen();
          }

          // Caso contrário, direciona para LoginScreen
          return const LoginScreen();
        },
      ),
    );
  }
}
