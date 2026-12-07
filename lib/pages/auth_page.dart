import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/api_service.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> with TickerProviderStateMixin {
  final PageController _pageController = PageController();

  late AnimationController _splashAnimationController;
  late Animation<double> _logoFadeAnimation;
  late Animation<double> _nubeScaleAnimation;

  late AnimationController _glowAnimationController;
  late Animation<double> _glowOscilationAnimation;

  bool _mostrarSplash = false;
  bool _ocultarFormulariosParaTransicion = false;
  String _emailUsuarioActual = "";
  String _fotoPerfilBase64 = "";

  final Map<String, String> _mapaZonasCP = {
    'San Isidro': '1642',
    'Beccar': '1643',
    'Acassuso': '1641',
    'Martínez': '1640',
  };

  String _localidadSeleccionada = 'San Isidro';

  final TextEditingController _emailLoginCtrl = TextEditingController();
  final TextEditingController _passwordLoginCtrl = TextEditingController();
  final TextEditingController _nombreRegistroCtrl = TextEditingController();
  final TextEditingController _emailRegistroCtrl = TextEditingController();
  final TextEditingController _passwordRegistroCtrl = TextEditingController();
  final TextEditingController _confirmPasswordRegistroCtrl = TextEditingController();
  final TextEditingController _telefonoCtrl = TextEditingController();
  final TextEditingController _direccionCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();

    _splashAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _logoFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _splashAnimationController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeIn),
      ),
    );

    _nubeScaleAnimation = Tween<double>(begin: 0.7, end: 1.2).animate(
      CurvedAnimation(
        parent: _splashAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    _glowAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _glowOscilationAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _glowAnimationController, curve: Curves.easeInOut),
    );

    if (_mostrarSplash) {
      _ejecutarSplash();
    }
  }

  Future<void> _ejecutarSplash() async {
    await _splashAnimationController.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) {
      setState(() => _mostrarSplash = false);
    }
  }

  @override
  void dispose() {
    _splashAnimationController.dispose();
    _glowAnimationController.dispose();
    _pageController.dispose();
    _confirmPasswordRegistroCtrl.dispose();
    _emailLoginCtrl.dispose();
    _passwordLoginCtrl.dispose();
    _nombreRegistroCtrl.dispose();
    _emailRegistroCtrl.dispose();
    _passwordRegistroCtrl.dispose();
    _telefonoCtrl.dispose();
    _direccionCtrl.dispose();
    super.dispose();
  }

  bool _esAdmin(Map<dynamic, dynamic> usuario) {
    final dynamic valorAdmin = usuario['Admin'] ?? usuario['admin'] ?? usuario['esAdmin'] ?? false;
    if (valorAdmin is bool) return valorAdmin;
    if (valorAdmin is num) return valorAdmin == 1;
    final String texto = valorAdmin.toString().trim().toLowerCase();
    return texto == 'true' || texto == '1' || texto == 'admin';
  }

  InputDecoration _buildInputStyle(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 16),
      filled: true,
      fillColor: Colors.white.withOpacity(0.02),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08), width: 1.2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08), width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFF2F80ED), width: 1.8),
      ),
    );
  }

  Widget _buildBotonEstilizado(String texto, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF2F80ED),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2F80ED).withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          texto,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Future<void> _ejecutarFlujoLogin() async {
    final String email = _emailLoginCtrl.text.trim();
    final String password = _passwordLoginCtrl.text.trim();
    if (email.isEmpty || password.isEmpty) return;

    final usuario = await ApiService.login(email, password);
    if (usuario is Map) {
      final bool isAdmin = _esAdmin(usuario);
      final String emailSincronizado =
      (usuario['Email'] ?? usuario['email'] ?? email).toString();

      setState(() => _ocultarFormulariosParaTransicion = true);

      if (isAdmin) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('email', emailSincronizado);
        await Future.delayed(const Duration(milliseconds: 150));
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/admin-panel');
        return;
      }

      final String? telefono = (usuario['Telefono'] ?? usuario['telefono'])?.toString();
      final String? direccion = (usuario['Direccion'] ?? usuario['direccion'])?.toString();
      final String? nombre = (usuario['Nombre'] ?? usuario['nombre'])?.toString();
      final String? cp =
      (usuario['CodigoPostal'] ?? usuario['codigoPostal'] ?? usuario['cp'])?.toString();

      if (telefono == null || telefono.isEmpty || direccion == null || direccion.isEmpty) {
        setState(() {
          _ocultarFormulariosParaTransicion = false;
          _emailUsuarioActual = emailSincronizado;
        });
        _pageController.animateToPage(
          2,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Por favor, completa tu configuración inicial.')),
        );
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('email', emailSincronizado);
        await prefs.setString('user_name', nombre ?? 'CLIENTE');
        await prefs.setString('user_phone', telefono);
        await prefs.setString('user_address', direccion);
        await prefs.setString('user_cp', cp ?? '1642');

        await Future.delayed(const Duration(milliseconds: 150));
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/catalogo', arguments: usuario);
      }
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email o contraseña incorrectos.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _seleccionarFotoPerfil() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 40);
    if (image != null) {
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fotoPerfilBase64 = base64Encode(bytes);
      });
    }
  }

  void _mostrarModalRecuperacion(BuildContext context) {
    final TextEditingController emailRecuperacionController = TextEditingController();
    bool enviando = false;

    showDialog(
      context: context,
      barrierDismissible: !enviando,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: AlertDialog(
                backgroundColor: const Color(0xFF0D1224),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(color: Colors.white.withOpacity(0.08), width: 1.1),
                ),
                title: const Row(
                  children: [
                    Icon(Icons.lock_reset_rounded, color: Color(0xFF2F80ED), size: 28),
                    SizedBox(width: 10),
                    Text(
                      "Recuperar Clave",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                    ),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Ingresá tu correo electrónico. Te enviaremos una contraseña provisoria de forma inmediata.",
                      style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: emailRecuperacionController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Colors.white),
                      decoration: _buildInputStyle('ejemplo@correo.com'),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: enviando ? null : () => Navigator.pop(context),
                    child: Text("Cancelar", style: TextStyle(color: Colors.white.withOpacity(0.4))),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2F80ED),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    onPressed: enviando
                        ? null
                        : () async {
                      final email = emailRecuperacionController.text.trim();
                      if (email.isEmpty || !email.contains("@")) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Ingresá un correo electrónico válido."),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }

                      setModalState(() => enviando = true);
                      final resultadoBack = await ApiService.solicitarClaveProvisoria(email);

                      if (resultadoBack != null) {
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("¡Correo enviado con éxito! Revisá tu bandeja de entrada. 📬"),
                            backgroundColor: Color(0xff008f7a),
                          ),
                        );
                      } else {
                        setModalState(() => enviando = false);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("El correo ingresado no pertenece a un usuario registrado."),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
                    child: enviando
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                        : const Text("Enviar", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF02040A),
      body: Stack(
        children: [
          Positioned(
            top: -200,
            right: -200,
            child: ScaleTransition(
              scale: _glowOscilationAnimation,
              child: Container(
                width: 650,
                height: 650,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF00D2FF).withOpacity(0.24),
                      const Color(0xFF00D2FF).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -250,
            right: -250,
            child: ScaleTransition(
              scale: _glowOscilationAnimation,
              child: Container(
                width: 700,
                height: 700,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF2F80ED).withOpacity(0.25),
                      const Color(0xFF2F80ED).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -150,
            left: -150,
            child: ScaleTransition(
              scale: _glowOscilationAnimation,
              child: Container(
                width: 600,
                height: 600,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF7C3AED).withOpacity(0.18),
                      const Color(0xFF7C3AED).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              switchInCurve: Curves.easeInOutCubic,
              switchOutCurve: Curves.easeInOutCubic,
              transitionBuilder: (Widget child, Animation<double> animation) {
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
                    child: child,
                  ),
                );
              },
              child: _mostrarSplash
                  ? _buildSplashContenido()
                  : AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: _ocultarFormulariosParaTransicion ? 0.0 : 1.0,
                child: _buildFormulariosContenido(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSplashContenido() {
    return Center(
      key: const ValueKey('SplashEtapa1'),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ScaleTransition(
            scale: _nubeScaleAnimation,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withOpacity(0.14),
                    const Color(0xFF2F80ED).withOpacity(0.06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          FadeTransition(
            opacity: _logoFadeAnimation,
            child: SizedBox(
              width: 200,
              height: 200,
              child: ClipOval(
                child: Image.asset(
                  'assets/images/Intro.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormulariosContenido() {
    return SafeArea(
      key: const ValueKey('FormulariosEtapa2'),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: SizedBox(
            width: 360,
            height: 720,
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
    );
  }

  Widget _buildLoginEtapa2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 60),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/catalogo');
              }
            },
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white54, size: 18),
            label: Text(
              'Volver al menú',
              style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 13),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Iniciar Sesión',
          style: TextStyle(
            fontSize: 38,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              '¿No tienes cuenta? ',
              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 15),
            ),
            GestureDetector(
              onTap: () => _pageController.animateToPage(
                1,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              ),
              child: const Text(
                'Regístrate',
                style: TextStyle(color: Color(0xFF00D2FF), fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ],
        ),
        const SizedBox(height: 44),
        TextField(
          controller: _emailLoginCtrl,
          style: const TextStyle(color: Colors.white),
          textInputAction: TextInputAction.next,
          decoration: _buildInputStyle('Usuario o Email'),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _passwordLoginCtrl,
          obscureText: true,
          style: const TextStyle(color: Colors.white),
          textInputAction: TextInputAction.done,
          onSubmitted: (value) async {
            await _ejecutarFlujoLogin();
          },
          decoration: _buildInputStyle('Contraseña'),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(top: 8.0, right: 2.0),
            child: TextButton(
              onPressed: () => _mostrarModalRecuperacion(context),
              child: Text(
                '¿Olvidaste tu contraseña?',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Align(
          alignment: Alignment.centerRight,
          child: _buildBotonEstilizado('Entrar', () async {
            await _ejecutarFlujoLogin();
          }),
        ),
      ],
    );
  }

  Widget _buildRegistroEtapa3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 40),
        const Text(
          'Crear cuenta',
          style: TextStyle(
            fontSize: 38,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              '¿Ya tienes cuenta? ',
              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 15),
            ),
            GestureDetector(
              onTap: () => _pageController.animateToPage(
                0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              ),
              child: const Text(
                'Entrar',
                style: TextStyle(color: Color(0xFF00D2FF), fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ],
        ),
        const SizedBox(height: 36),
        TextField(
          controller: _nombreRegistroCtrl,
          style: const TextStyle(color: Colors.white),
          textInputAction: TextInputAction.next,
          decoration: _buildInputStyle('Nombre completo'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _emailRegistroCtrl,
          style: const TextStyle(color: Colors.white),
          textInputAction: TextInputAction.next,
          decoration: _buildInputStyle('Email'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _passwordRegistroCtrl,
          obscureText: true,
          style: const TextStyle(color: Colors.white),
          textInputAction: TextInputAction.next,
          decoration: _buildInputStyle('Contraseña'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _confirmPasswordRegistroCtrl,
          obscureText: true,
          style: const TextStyle(color: Colors.white),
          textInputAction: TextInputAction.done,
          decoration: _buildInputStyle('Confirmar contraseña'),
        ),
        const SizedBox(height: 32),
        Align(
          alignment: Alignment.centerRight,
          child: _buildBotonEstilizado('Crear', () async {
            final String nombre = _nombreRegistroCtrl.text.trim();
            final String email = _emailRegistroCtrl.text.trim();
            final String password = _passwordRegistroCtrl.text.trim();
            final String confirmPassword = _confirmPasswordRegistroCtrl.text.trim();

            if (nombre.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
              return;
            }

            if (password != confirmPassword) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Las contraseñas ingresadas no coinciden.'),
                  backgroundColor: Colors.redAccent,
                ),
              );
              return;
            }

            final usuarioCreado = await ApiService.registrar(nombre, email, password);
            if (usuarioCreado != null && mounted) {
              setState(() => _emailUsuarioActual = email);
              _pageController.animateToPage(
                2,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOut,
              );
            }
          }),
        ),
      ],
    );
  }

  Widget _buildPrimerosPasosEtapa4() {
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 40),
            const Text(
              'Primeros pasos',
              style: TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sube tu foto de perfil',
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 16),
                ),
                GestureDetector(
                  onTap: _seleccionarFotoPerfil,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.02),
                      border: Border.all(
                        color: _fotoPerfilBase64.isNotEmpty
                            ? const Color(0xff008f7a)
                            : Colors.white.withOpacity(0.08),
                        width: 1.5,
                      ),
                    ),
                    child: _fotoPerfilBase64.isNotEmpty
                        ? const Icon(Icons.check_circle, size: 28, color: Color(0xff008f7a))
                        : Icon(Icons.note_add_outlined, size: 24, color: Colors.white.withOpacity(0.5)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _telefonoCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(color: Colors.white),
              textInputAction: TextInputAction.next,
              decoration: _buildInputStyle('Celular de contacto'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _direccionCtrl,
              style: const TextStyle(color: Colors.white),
              textInputAction: TextInputAction.next,
              decoration: _buildInputStyle('Dirección (Calle y Altura)'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _localidadSeleccionada,
              dropdownColor: const Color(0xFF0D1224),
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: _buildInputStyle('Seleccionar Localidad'),
              selectedItemBuilder: (BuildContext context) {
                return _mapaZonasCP.keys.map<Widget>((String zona) {
                  return Text(zona, style: const TextStyle(color: Colors.white));
                }).toList();
              },
              items: _mapaZonasCP.keys.map((String zona) {
                return DropdownMenuItem<String>(
                  value: zona,
                  child: Text(zona, style: const TextStyle(color: Colors.white70)),
                );
              }).toList(),
              onChanged: (String? nuevaZona) {
                if (nuevaZona != null) {
                  setState(() {
                    _localidadSeleccionada = nuevaZona;
                  });
                }
              },
            ),
          ],
        ),
        Positioned(
          bottom: 20,
          right: 0,
          child: _buildBotonEstilizado('Iniciar', () async {
            final String tel = _telefonoCtrl.text.trim();
            final String dir = _direccionCtrl.text.trim();
            final String nombre = _nombreRegistroCtrl.text.trim();

            final String ciu = _localidadSeleccionada;
            final String cp = _mapaZonasCP[_localidadSeleccionada] ?? '1642';

            if (tel.isEmpty || dir.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Por favor, completa todos los campos de envío.')),
              );
              return;
            }

            final RegExp regexDireccion = RegExp(r'.+\s+\d+.*$');
            if (!regexDireccion.hasMatch(dir)) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Falta la altura en la dirección. Ejemplo: Av. Centenario 1420'),
                  backgroundColor: Colors.orangeAccent,
                ),
              );
              return;
            }

            setState(() => _ocultarFormulariosParaTransicion = true);

            final bool ok = await ApiService.completarPerfil(
              email: _emailUsuarioActual,
              telefono: tel,
              direccion: dir,
              ciudad: ciu,
              codigoPostal: cp,
              fotoPerfil: _fotoPerfilBase64,
            );

            if (ok) {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('email', _emailUsuarioActual);
              await prefs.setString('user_name', nombre.isEmpty ? 'NUEVO CLIENTE' : nombre);
              await prefs.setString('user_phone', tel);
              await prefs.setString('user_address', dir);
              await prefs.setString('user_cp', cp);

              await Future.delayed(const Duration(milliseconds: 150));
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
              setState(() => _ocultarFormulariosParaTransicion = false);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Error al guardar los datos logísticos en el servidor.'),
                  backgroundColor: Colors.redAccent,
                ),
              );
            }
          }),
        ),
      ],
    );
  }
}