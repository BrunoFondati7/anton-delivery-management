import 'package:flutter/material.dart';
import 'package:forrajeria_anton_envios/pages/auth_page.dart';
import 'client/screens/menu_principal_screen.dart';
import 'admin/screens/admin_panel_screen.dart';

void main() {
  runApp(const ForrajeriaApp());
}

class ForrajeriaApp extends StatelessWidget {
  const ForrajeriaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Forrajería Anton Envíos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        // Definimos el azul como color primordial del sistema
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00468C), // Un azul sólido de base
          brightness: Brightness.light,
        ),
      ),

      // La aplicación arranca de forma nativa por la pantalla de Autenticación (Splash -> Login)
      home: const AuthPage(),

      // 🚀 SISTEMA DE RUTAS: Mapeado milimétricamente con los Navigators de tu AuthPage
      routes: {
        '/auth': (context) => const AuthPage(),
        '/catalogo': (context) => const MenuPrincipalScreen(), // 👈 Destino para el Cliente (Menú de compras)
        '/admin-panel': (context) => const AdminPanelScreen(), // 👈 Destino unificado para el Administrador
      },
    );
  }
}