import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image_picker/image_picker.dart';
import '../../shared/api_service.dart';
import '../controllers/carrito_controller.dart';

class MiPerfilScreen extends StatefulWidget {
  const MiPerfilScreen({super.key});

  @override
  State<MiPerfilScreen> createState() => _MiPerfilScreenState();
}

class _MiPerfilScreenState extends State<MiPerfilScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  // Controladores de datos de usuario
  final _nombreController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _direccionController = TextEditingController();
  final _emailController = TextEditingController();

  // Controladores exclusivos de Seguridad
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Configuración del dropdown logístico (San Isidro, Beccar, Acassuso, Martínez)
  final Map<String, String> _mapaZonasCP = {
    'San Isidro': '1642',
    'Beccar': '1643',
    'Acassuso': '1641',
    'Martínez': '1640',
  };
  String _localidadSeleccionada = 'San Isidro';

  bool _cargando = true;
  bool _tieneCuentaActiva = false;
  String _fotoBase64 = "";
  final _carrito = CarritoController();

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _cargarDatosPerfil();

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _telefonoController.dispose();
    _direccionController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  // 📂 Lee los datos guardados en el disco local apenas abre la pantalla
  Future<void> _cargarDatosPerfil() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final String cpGuardado =
          prefs.getString('perfil_cp') ?? prefs.getString('user_cp') ?? '1642';

      String localidadInicial = 'San Isidro';
      _mapaZonasCP.forEach((key, value) {
        if (value == cpGuardado.trim()) {
          localidadInicial = key;
        }
      });

      final String emailGuardado =
      (prefs.getString('email') ?? prefs.getString('user_email') ?? '').trim();

      if (!mounted) return;
      setState(() {
        _nombreController.text =
            prefs.getString('perfil_nombre') ?? prefs.getString('user_name') ?? '';
        _telefonoController.text =
            prefs.getString('perfil_telefono') ?? prefs.getString('user_phone') ?? '';
        _direccionController.text =
            prefs.getString('perfil_direccion') ?? prefs.getString('user_address') ?? '';
        _emailController.text = emailGuardado;
        _tieneCuentaActiva = emailGuardado.isNotEmpty;
        _localidadSeleccionada = localidadInicial;
        _fotoBase64 =
            prefs.getString('user_photo') ?? prefs.getString('perfil_foto') ?? '';
        _cargando = false;
      });
    } catch (e) {
      debugPrint("Error al cargar el perfil local: $e");
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  // 📸 Abre la galería, procesa la imagen y la almacena localmente al instante
  Future<void> _cambiarFotoPerfil() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 200,
        maxHeight: 200,
        imageQuality: 30,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        final String base64String =
        base64Encode(bytes).replaceAll('\n', '').replaceAll('\r', '').trim();

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_photo', base64String);
        await prefs.setString('perfil_foto', base64String);

        if (!mounted) return;
        setState(() {
          _fotoBase64 = base64String;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Foto de perfil actualizada correctamente! 📸'),
            backgroundColor: Color(0xff008f7a),
          ),
        );
      }
    } catch (e) {
      debugPrint("❌ ERROR AL CAMBIAR LA FOTO DE PERFIL: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar la foto: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // 💾 Guarda siempre en SharedPreferences y, si hay email de cuenta, sincroniza con el backend
  Future<void> _guardarDatosPerfil() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _cargando = true);
    final prefs = await SharedPreferences.getInstance();

    final String nombre = _nombreController.text.trim();
    final String telefono = _telefonoController.text.trim();
    final String direccion = _direccionController.text.trim();
    final String cpAsignado = _mapaZonasCP[_localidadSeleccionada] ?? '1642';
    final String nuevaPassword = _passwordController.text.trim();

    String emailActivo = _emailController.text.trim();
    if (emailActivo.isEmpty) {
      emailActivo =
          (prefs.getString('email') ?? prefs.getString('user_email') ?? '').trim();
    }

    try {
      bool sincronizadoBackend = false;

      if (emailActivo.isNotEmpty) {
        final String passwordAEnviar =
        nuevaPassword.isNotEmpty ? nuevaPassword : "********";

        sincronizadoBackend = await ApiService.completarPerfil(
          email: emailActivo,
          telefono: telefono,
          direccion: direccion,
          ciudad: _localidadSeleccionada,
          codigoPostal: cpAsignado,
          fotoPerfil: _fotoBase64,
          password: passwordAEnviar,
        );
      }

      // Guardado local siempre disponible (funciona tanto con cuenta como como invitado)
      await prefs.setString('perfil_nombre', nombre);
      await prefs.setString('perfil_telefono', telefono);
      await prefs.setString('perfil_direccion', direccion);
      await prefs.setString('perfil_cp', cpAsignado);
      await prefs.setString('user_photo', _fotoBase64);
      await prefs.setString('perfil_foto', _fotoBase64);

      await prefs.setString('user_name', nombre);
      await prefs.setString('user_phone', telefono);
      await prefs.setString('user_address', direccion);
      await prefs.setString('user_cp', cpAsignado);

      _passwordController.clear();
      _confirmPasswordController.clear();

      if (!mounted) return;
      setState(() {
        _cargando = false;
        _tieneCuentaActiva = emailActivo.isNotEmpty;
      });

      final String mensajeExito = emailActivo.isEmpty
          ? '¡Datos de envío guardados en este dispositivo! 💾'
          : (sincronizadoBackend
          ? '¡Perfil actualizado con éxito! 💾🟢'
          : '¡Datos guardados localmente! (No se pudo sincronizar con el servidor)');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensajeExito),
          backgroundColor: const Color(0xff008f7a),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al actualizar el perfil: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _cerrarSesionOLimpiar() async {
    _carrito.limpiarCarrito();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;
    if (_tieneCuentaActiva) {
      Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
    } else {
      await _cargarDatosPerfil();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Datos locales borrados.'),
          backgroundColor: Color(0xFF2F80ED),
        ),
      );
    }
  }

  Future<void> _abrirWhatsAppSoporte() async {
    const stringTelefono = "5491140366504";
    const mensaje = "Hola! Tengo una consulta desde la app de la Forrajería.";
    final url =
    Uri.parse("https://wa.me/$stringTelefono?text=${Uri.encodeComponent(mensaje)}");

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir WhatsApp.')),
      );
    }
  }

  Future<void> _compartirAplicacion() async {
    const String mensajeDifusion =
        '¡Hola! Te dejo la web de Forrajería Antón para hacer tus pedidos online con envío a domicilio: https://forrajeriaanton.vercel.app';

    try {
      await Share.share(mensajeDifusion, subject: 'Catálogo de Forrajería Antón 🍖');
    } catch (e) {
      await Clipboard.setData(const ClipboardData(text: mensajeDifusion));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('📋 ¡Enlace copiado al portapapeles para compartir!'),
          backgroundColor: Color(0xff061a37),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF02040A),
      body: Stack(
        children: [
          Positioned(
            top: -60,
            left: -60,
            child: ScaleTransition(
              scale: _glowAnimation,
              child: Container(
                width: 360,
                height: 360,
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
          Positioned(
            bottom: -60,
            right: -60,
            child: ScaleTransition(
              scale: _glowAnimation,
              child: Container(
                width: 400,
                height: 400,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF2F80ED).withOpacity(0.24),
                      const Color(0xFF2F80ED).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: _cargando
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF2F80ED)))
                : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _cambiarFotoPerfil,
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 32,
                                backgroundColor: Colors.white.withOpacity(0.04),
                                backgroundImage: _fotoBase64.isNotEmpty
                                    ? MemoryImage(base64Decode(_fotoBase64))
                                    : null,
                                child: _fotoBase64.isEmpty
                                    ? const Icon(Icons.person, color: Colors.white70, size: 32)
                                    : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF2F80ED),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.camera_alt,
                                      size: 12, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Mi Perfil",
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _tieneCuentaActiva
                                    ? "Gestioná tu información y seguridad"
                                    : "Tus datos de entrega quedan guardados en este dispositivo",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withOpacity(0.4),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20.0),
                      child: Divider(color: Colors.white.withOpacity(0.05), height: 1),
                    ),
                    _buildSeccionContenedorCrystal(
                      titulo: "Datos de Usuario y Entrega",
                      icono: Icons.badge_outlined,
                      children: [
                        _buildInputCrystal(
                          controller: _nombreController,
                          label: "Nombre Completo",
                        ),
                        const SizedBox(height: 16),
                        _buildInputCrystal(
                          controller: _telefonoController,
                          label: "Teléfono / WhatsApp",
                          keyboardType: TextInputType.phone,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                        const SizedBox(height: 16),
                        _buildInputCrystal(
                          controller: _direccionController,
                          label: "Dirección de Entrega (Calle y Altura)",
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return "Este campo es obligatorio";
                            }
                            if (value.trim().length < 4) {
                              return "Ingresá una dirección válida";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _localidadSeleccionada,
                          dropdownColor: const Color(0xFF0D1224),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: _buildInputStyleCrystal('Seleccionar Localidad / Zona'),
                          selectedItemBuilder: (BuildContext context) {
                            return _mapaZonasCP.keys.map<Widget>((String zona) {
                              return Text(zona, style: const TextStyle(color: Colors.white));
                            }).toList();
                          },
                          items: _mapaZonasCP.keys.map((String zona) {
                            return DropdownMenuItem<String>(
                              value: zona,
                              child: Text(
                                zona,
                                style: const TextStyle(color: Colors.white70, fontSize: 15),
                              ),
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
                    if (_tieneCuentaActiva) ...[
                      const SizedBox(height: 20),
                      _buildSeccionContenedorCrystal(
                        titulo: "Seguridad de la Cuenta",
                        icono: Icons.shield_outlined,
                        children: [
                          Text(
                            "Si deseás cambiar tu contraseña de acceso, completá los siguientes campos. De lo contrario, dejalos vacíos.",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withOpacity(0.4),
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildInputCrystal(
                            controller: _passwordController,
                            label: "Nueva Contraseña",
                            obscureText: true,
                            validator: (value) => null,
                          ),
                          const SizedBox(height: 16),
                          _buildInputCrystal(
                            controller: _confirmPasswordController,
                            label: "Confirmar Nueva Contraseña",
                            obscureText: true,
                            validator: (value) {
                              if (_passwordController.text.isNotEmpty &&
                                  value != _passwordController.text) {
                                return "Las contraseñas ingresadas no coinciden";
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2F80ED),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          elevation: 4,
                          shadowColor: const Color(0xFF2F80ED).withOpacity(0.25),
                        ),
                        onPressed: _guardarDatosPerfil,
                        icon: const Icon(Icons.save_as_outlined, color: Colors.white),
                        label: Text(
                          _tieneCuentaActiva
                              ? "Actualizar Perfil Completo"
                              : "Guardar Datos de Envío",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24.0),
                      child: Divider(color: Colors.white.withOpacity(0.05), height: 1),
                    ),
                    const Text(
                      "Soporte y Difusión",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: _abrirWhatsAppSoporte,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                color: const Color(0xFF02040A).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.05),
                                  width: 1.1,
                                ),
                              ),
                              child: const Column(
                                children: [
                                  Icon(Icons.chat_bubble_outline_rounded,
                                      color: Color(0xFF00D2FF), size: 24),
                                  SizedBox(height: 8),
                                  Text(
                                    "WhatsApp",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: InkWell(
                            onTap: _compartirAplicacion,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                color: const Color(0xFF02040A).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.05),
                                  width: 1.1,
                                ),
                              ),
                              child: const Column(
                                children: [
                                  Icon(Icons.share_outlined,
                                      color: Color(0xFF2F80ED), size: 24),
                                  SizedBox(height: 8),
                                  Text(
                                    "Compartir Web",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24.0),
                      child: Divider(color: Colors.white.withOpacity(0.05), height: 1),
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.redAccent, width: 1.2),
                          backgroundColor: Colors.red.withOpacity(0.03),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: _cerrarSesionOLimpiar,
                        icon: const Icon(Icons.logout_rounded,
                            color: Colors.redAccent, size: 20),
                        label: Text(
                          _tieneCuentaActiva ? "Cerrar Sesión" : "Borrar Datos Guardados",
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeccionContenedorCrystal({
    required String titulo,
    required IconData icono,
    required List<Widget> children,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF040712).withOpacity(0.35),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withOpacity(0.05), width: 1.1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icono, size: 20, color: const Color(0xFF00D2FF)),
                  const SizedBox(width: 8),
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                child: Divider(color: Colors.white.withOpacity(0.05), height: 1),
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputStyleCrystal(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: Colors.white.withOpacity(0.35),
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      filled: true,
      fillColor: const Color(0xFF040712).withOpacity(0.2),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.05), width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF2F80ED), width: 1.8),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
    );
  }

  Widget _buildInputCrystal({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      inputFormatters: inputFormatters,
      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
      validator: validator ?? (value) => (value == null || value.trim().isEmpty) ? "Este campo es obligatorio" : null,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: Colors.white.withOpacity(0.35),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        filled: true,
        fillColor: const Color(0xFF040712).withOpacity(0.2),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.05), width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF2F80ED), width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      ),
    );
  }
}