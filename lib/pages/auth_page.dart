import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 🚀 NUEVO
import '../shared/api_service.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({Key? key}) : super(key: key);

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> with SingleTickerProviderStateMixin {
  // ... (Tus variables iniciales se mantienen exactamente igual)
  final PageController _pageController = PageController();
  late AnimationController _logoAnimationController;
  late Animation<double> _logoScaleAnimation;
  bool _mostrarSplash = true;
  String _emailUsuarioActual = "";
  String _fotoPerfilBase64 = "";

  final TextEditingController _emailLoginCtrl = TextEditingController();
  final TextEditingController _passwordLoginCtrl = TextEditingController();
  final TextEditingController _nombreRegistroCtrl = TextEditingController();
  final TextEditingController _emailRegistroCtrl = TextEditingController();
  final TextEditingController _passwordRegistroCtrl = TextEditingController();
  final TextEditingController _telefonoCtrl = TextEditingController();
  final TextEditingController _direccionCtrl = TextEditingController();
  final TextEditingController _ciudadCtrl = TextEditingController();
  final TextEditingController _codigoPostalCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _logoAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _logoScaleAnimation = CurvedAnimation(
      parent: _logoAnimationController,
      curve: Curves.easeOutBack,
    );
    _ejecutarSplash();
  }

  Future<void> _ejecutarSplash() async {
    _logoAnimationController.forward();
    await Future.delayed(const Duration(milliseconds: 2500));
    if (mounted) {
      setState(() => _mostrarSplash = false);
    }
  }

  @override
  void dispose() {
    _logoAnimationController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  InputDecoration _buildInputStyle(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xff758a9f), fontSize: 16),
      filled: true,
      fillColor: Colors.white.withOpacity(0.15),
      contentPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: Color(0xff0d1b2a), width: 1.8),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: Color(0xff008f7a), width: 2.2),
      ),
    );
  }

  Widget _buildBotonEstilizado(String texto, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(26),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
        decoration: BoxDecoration(
          color: const Color(0xff061a37),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Text(
          texto,
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Future<void> _seleccionarFotoPerfil() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 40);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _fotoPerfilBase64 = base64Encode(bytes);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_mostrarSplash) return _buildSplashEtapa1();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xffbfe3f1), Color(0xfff8f9fa), Color(0xffa1c4fd)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: SizedBox(
                width: 360,
                height: 760,
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildLoginEtapa2(),
                    _buildRegistroEtapa3(),
                    _buildPrimerosPasosEtapa4(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSplashEtapa1() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xffbfe3f1), Color(0xfff8f9fa), Color(0xffa1c4fd)],
          ),
        ),
        child: Center(
          child: ScaleTransition(
            scale: _logoScaleAnimation,
            child: SizedBox(
              width: 240,
              height: 240,
              child: ClipOval(
                child: Image.asset(
                  'assets/images/Intro.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginEtapa2() {
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 140),
            const Text(
              'Iniciar Sesion',
              style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xff0d1b2a)),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text('No tienes cuenta? ', style: TextStyle(color: Color(0xff2d3748), fontSize: 16)),
                GestureDetector(
                  onTap: () => _pageController.animateToPage(1, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut),
                  child: const Text('Registrate', style: TextStyle(color: Color(0xff0d1b2a), fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
            const SizedBox(height: 40),
            TextField(controller: _emailLoginCtrl, decoration: _buildInputStyle('Usuario')),
            const SizedBox(height: 18),
            TextField(controller: _passwordLoginCtrl, obscureText: true, decoration: _buildInputStyle('Contraseña')),
          ],
        ),
        Positioned(
          bottom: 40,
          right: 0,
          child: _buildBotonEstilizado('Entrar', () async {
            String email = _emailLoginCtrl.text.trim();
            String password = _passwordLoginCtrl.text.trim();
            if (email.isEmpty || password.isEmpty) return;

            final usuario = await ApiService.login(email, password);
            if (usuario != null) {
              bool isAdmin = usuario['Admin'] ?? usuario['admin'] ?? false;
              if (isAdmin) {
                Navigator.pushReplacementNamed(context, '/admin-panel');
                return;
              }

              String? telefono = usuario['Telefono'] ?? usuario['telefono'];
              String? direccion = usuario['Direccion'] ?? usuario['direccion'];
              String? nombre = usuario['Nombre'] ?? usuario['nombre'];
              String? cp = usuario['CodigoPostal'] ?? usuario['codigoPostal'] ?? usuario['cp'];

              if (telefono == null || telefono.isEmpty || direccion == null || direccion.isEmpty) {
                setState(() {
                  _emailUsuarioActual = usuario['Email'] ?? usuario['email'] ?? email;
                });

                _pageController.animateToPage(
                    2,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeInOut
                );

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Por favor, completa tu configuración inicial.')),
                );
              } else {
                // 🚀 PERSISTENCIA AL LOGUEAR: Guardamos en SharedPreferences para que el carrito lo lea directo
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('user_name', nombre ?? 'CLIENTE');
                await prefs.setString('user_phone', telefono);
                await prefs.setString('user_address', direccion);
                await prefs.setString('user_cp', cp ?? '1642');

                if (!mounted) return;
                Navigator.pushReplacementNamed(
                  context,
                  '/catalogo',
                  arguments: usuario,
                );
              }
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Email o contraseña incorrectos.')),
              );
            }
          }),
        )
      ],
    );
  }

  Widget _buildRegistroEtapa3() {
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 140),
            const Text('Crear cuenta', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xff0d1b2a))),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text('Ya tienes cuenta? ', style: TextStyle(color: Color(0xff2d3748), fontSize: 16)),
                GestureDetector(
                  onTap: () => _pageController.animateToPage(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut),
                  child: const Text('Entrar', style: TextStyle(color: Color(0xff0d1b2a), fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
            const SizedBox(height: 40),
            TextField(controller: _nombreRegistroCtrl, decoration: _buildInputStyle('Nombre completo')),
            const SizedBox(height: 18),
            TextField(controller: _emailRegistroCtrl, decoration: _buildInputStyle('Email')),
            const SizedBox(height: 18),
            TextField(controller: _passwordRegistroCtrl, obscureText: true, decoration: _buildInputStyle('Contraseña')),
          ],
        ),
        Positioned(
          bottom: 40,
          right: 0,
          child: _buildBotonEstilizado('Crear', () async {
            String nombre = _nombreRegistroCtrl.text.trim();
            String email = _emailRegistroCtrl.text.trim();
            String password = _passwordRegistroCtrl.text.trim();

            if (nombre.isEmpty || email.isEmpty || password.isEmpty) return;

            final usuarioCreado = await ApiService.registrar(nombre, email, password);
            if (usuarioCreado != null) {
              setState(() => _emailUsuarioActual = email);
              _pageController.animateToPage(2, duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
            }
          }),
        )
      ],
    );
  }

  Widget _buildPrimerosPasosEtapa4() {
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 60),
            const Text(
                'Primeros pasos',
                style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xff0d1b2a), letterSpacing: 0.5)
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Sube tu foto de perfil', style: TextStyle(color: Color(0xff2d3748), fontSize: 16)),
                GestureDetector(
                  onTap: _seleccionarFotoPerfil,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xff0d1b2a).withOpacity(0.06),
                      border: _fotoPerfilBase64.isNotEmpty
                          ? Border.all(color: const Color(0xff008f7a), width: 2)
                          : null,
                    ),
                    child: _fotoPerfilBase64.isNotEmpty
                        ? const Icon(Icons.check_circle, size: 30, color: Color(0xff008f7a))
                        : const Icon(Icons.note_add_outlined, size: 28, color: Color(0xff0d1b2a)),
                  ),
                )
              ],
            ),
            const SizedBox(height: 28),
            TextField(controller: _telefonoCtrl, decoration: _buildInputStyle('Celular de contacto')),
            const SizedBox(height: 14),
            TextField(controller: _direccionCtrl, decoration: _buildInputStyle('Direccion')),
            const SizedBox(height: 14),
            TextField(controller: _ciudadCtrl, decoration: _buildInputStyle('Ciudad')),
            const SizedBox(height: 14),
            TextField(controller: _codigoPostalCtrl, decoration: _buildInputStyle('Codigo postal')),
          ],
        ),
        Positioned(
          bottom: 40,
          right: 0,
          child: _buildBotonEstilizado('Iniciar', () async {
            String tel = _telefonoCtrl.text.trim();
            String dir = _direccionCtrl.text.trim();
            String ciu = _ciudadCtrl.text.trim();
            String cp = _codigoPostalCtrl.text.trim();
            String nombre = _nombreRegistroCtrl.text.trim();

            if (tel.isEmpty || dir.isEmpty || ciu.isEmpty || cp.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Por favor, completa todos los campos de envío.')),
              );
              return;
            }

            bool ok = await ApiService.completarPerfil(_emailUsuarioActual, tel, dir, ciu, cp, _fotoPerfilBase64);

            if (ok) {
              // 🚀 PERSISTENCIA AL REGISTRAR POR PRIMERA VEZ: Guardamos de inmediato en la memoria local
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('user_name', nombre.isEmpty ? 'NUEVO CLIENTE' : nombre);
              await prefs.setString('user_phone', tel);
              await prefs.setString('user_address', dir);
              await prefs.setString('user_cp', cp);

              if (!mounted) return;
              Navigator.pushReplacementNamed(
                context,
                '/catalogo',
                arguments: {
                  'Nombre': nombre,
                  'FotoPerfil': _fotoPerfilBase64,
                },
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Error al guardar los datos logísticos en el servidor.')),
              );
            }
          }),
        )
      ],
    );
  }
}