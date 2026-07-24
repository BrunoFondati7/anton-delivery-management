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
        // 🪐 El esquema de colores base para los componentes nativos
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2F80ED), // 🔥 Tu Azul Eléctrico unificado de Zentra
          brightness: Brightness.dark,       // 🌙 Pasa los íconos de la batería/hora del celular a Blanco
        ),
        // 🚀 EL FIX DEFINITIVO: Esta propiedad va acá afuera, directo en el ThemeData
        scaffoldBackgroundColor: const Color(0xFF040712), // Fondo negro absoluto anti-flashes en transiciones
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