import 'dart:convert'; // 🚀 Necesario para decodificar y codificar la foto en Base64
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image_picker/image_picker.dart'; // 🚀 Para abrir la galería nativa
import 'package:http/http.dart' as http; // Para el despacho directo de credenciales
import '../../shared/api_service.dart';
import '../controllers/carrito_controller.dart'; // Conexión con el estado global de compras

class MiPerfilScreen extends StatefulWidget {
  const MiPerfilScreen({super.key});

  @override
  State<MiPerfilScreen> createState() => _MiPerfilScreenState();
}

// 🎬 INYECTADO: TickerProviderStateMixin para soportar la animación líquida del fondo
class _MiPerfilScreenState extends State<MiPerfilScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  // Controladores de datos de usuario
  final _nombreController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _direccionController = TextEditingController();
  final _emailController = TextEditingController(); // Rastrillar el mail activo

  // Controladores exclusivos de Seguridad
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // 🚀 CONFIGURACIÓN DEL DROPDOWN LOGÍSTICO IDÉNTICO AL REGISTRO
  final Map<String, String> _mapaZonasCP = {
    'San Isidro': '1642',
    'Beccar': '1643',
    'Acassuso': '1641',
    'Martínez': '1640',
  };
  String _localidadSeleccionada = 'San Isidro'; // Arranca con un fallback seguro

  bool _cargando = true;
  String _fotoBase64 = ""; // Estado para renderizar la foto en vivo
  final _carrito = CarritoController();

  // 🎬 CONTROLADORES DE ANIMACIÓN
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _cargarDatosPerfil();

    // 🪐 CONFIGURACIÓN DEL GLOW VIVO (Movimiento orgánico de fondos neón)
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
    _glowController.dispose(); // 🚀 Limpieza del ticker
    super.dispose();
  }

  // 📂 Lee los datos guardados en el disco local apenas abre la pantalla
  void _cargarDatosPerfil() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      String? cpGuardado = prefs.getString('perfil_cp') ?? prefs.getString('user_cp') ?? '1642';

      // Enmascaramos el código postal viejo para seleccionar el string correspondiente en el Dropdown
      String localidadInicial = 'San Isidro';
      _mapaZonasCP.forEach((key, value) {
        if (value == cpGuardado.trim()) {
          localidadInicial = key;
        }
      });

      setState(() {
        _nombreController.text = prefs.getString('perfil_nombre') ?? prefs.getString('user_name') ?? '';
        _telefonoController.text = prefs.getString('perfil_telefono') ?? prefs.getString('user_phone') ?? '';
        _direccionController.text = prefs.getString('perfil_direccion') ?? prefs.getString('user_address') ?? '';

        // 🚀 BUSQUEDA DEL EMAIL ACTIVO SINCRO
        _emailController.text = prefs.getString('email') ?? prefs.getString('user_email') ?? '';

        _localidadSeleccionada = localidadInicial;
        _fotoBase64 = prefs.getString('user_photo') ?? '';
        _cargando = false;
      });
    } catch (e) {
      print("Error al cargar el perfil local: $e");
      setState(() => _cargando = false);
    }
  }

  // 📸 Abre la galería, procesa la imagen y la almacena localmente al instante
  Future<void> _cambiarFotoPerfil() async {
    try {
      final ImagePicker picker = ImagePicker();

      // 🚀 COMPRESIÓN AGRESIVA ANTI-BLOQUEO DE LOCALSTORAGE:
      // Reducimos las dimensiones a 200x200 para que el Base64 pese < 20KB
      final XFile? image = await picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 200,
          maxHeight: 200,
          imageQuality: 30
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        String base64String = base64Encode(bytes);

        // Limpiamos saltos de línea e inconsistencias del string
        base64String = base64String.replaceAll('\n', '').replaceAll('\r', '').trim();

        print("📸 TAMAÑO DEL BASE64 A GUARDAR: ${base64String.length} caracteres");

        final prefs = await SharedPreferences.getInstance();

        // 💾 Guardamos en las claves locales
        bool guardadoExitoso = await prefs.setString('user_photo', base64String);
        await prefs.setString('perfil_foto', base64String);

        print("💾 ¿GUARDADO EN LOCAL STORAGE EXITOSO?: $guardadoExitoso");

        setState(() {
          _fotoBase64 = base64String;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Foto de perfil actualizada correctamente! 📸'),
            backgroundColor: Color(0xff008f7a),
          ),
        );
      }
    } catch (e) {
      print("❌ ERROR AL CAMBIAR LA FOTO DE PERFIL: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar la foto: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // 💾 LÓGICA CONECTADA AL BACKEND
  void _guardarDatosPerfil() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _cargando = true);
    final prefs = await SharedPreferences.getInstance();

    String emailActivo = _emailController.text.trim();
    if (emailActivo.isEmpty) {
      emailActivo = prefs.getString('email') ?? prefs.getString('user_email') ?? '';
    }

    if (emailActivo.isEmpty) {
      setState(() => _cargando = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error de sesión: No se encontró un correo activo. Por favor, reingresá a tu cuenta.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    String nuevaPassword = _passwordController.text.trim();
    String cpAsignado = _mapaZonasCP[_localidadSeleccionada] ?? '1642';

    try {
      String passwordAEnviar = nuevaPassword.isNotEmpty ? nuevaPassword : "********";

      bool ok = await ApiService.completarPerfil(
        email: emailActivo,
        telefono: _telefonoController.text.trim(),
        direccion: _direccionController.text.trim(),
        ciudad: _localidadSeleccionada,
        codigoPostal: cpAsignado,
        fotoPerfil: _fotoBase64,
        password: passwordAEnviar,
      );

      if (!ok) {
        throw Exception("El servidor de Render rechazó la actualización.");
      }

      await prefs.setString('perfil_nombre', _nombreController.text.trim());
      await prefs.setString('perfil_telefono', _telefonoController.text.trim());
      await prefs.setString('perfil_direccion', _direccionController.text.trim());
      await prefs.setString('perfil_cp', cpAsignado);
      await prefs.setString('user_photo', _fotoBase64);

      await prefs.setString('user_name', _nombreController.text.trim());
      await prefs.setString('user_phone', _telefonoController.text.trim());
      await prefs.setString('user_address', _direccionController.text.trim());
      await prefs.setString('user_cp', cpAsignado);

      _passwordController.clear();
      _confirmPasswordController.clear();

      setState(() => _cargando = false);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Perfil actualizado con éxito! 💾🟢'),
          backgroundColor: Color(0xff008f7a),
        ),
      );

    } catch (e) {
      setState(() => _cargando = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Error al actualizar el perfil: $e'),
            backgroundColor: Colors.redAccent
        ),
      );
    }
  }

  void _cerrarSesion() async {
    _carrito.limpiarCarrito();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
  }

  void _abrirWhatsAppSoporte() async {
    const stringTelefono = "5491140366504";
    const mensaje = "Hola! Tengo una consulta desde la app de la Forrajería.";
    final url = Uri.parse("https://wa.me/$stringTelefono?text=${Uri.encodeComponent(mensaje)}");

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir WhatsApp.')),
      );
    }
  }

  void _compartirAplicacion() async {
    const String mensajeDifusion = '¡Hola! Te dejo la web de Forrajería Antón para hacer tus pedidos online con envío a domicilio: https://forrajeriaanton.vercel.app';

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
      backgroundColor: const Color(0xFF02040A), // Base ultra oscura Zentra unificada
      body: Stack(
        children: [
          // 🪐 GLOW VIVO 1: Foco Violeta arriba a la izquierda iluminando cabecera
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

          // 🪐 GLOW VIVO 2: Foco Azul Zentra inferior derecho empujando acciones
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

          // CAPA DE CONTENIDO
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
                    // Cabecera Estética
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
                                  child: const Icon(Icons.camera_alt, size: 12, color: Colors.white),
                                ),
                              )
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
                                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "Gestioná tu información y seguridad",
                                style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.4), fontWeight: FontWeight.w500),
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

                    // 🛡️ TARJETA 1: DATOS PERSONALES Y LOGÍSTICA
                    _buildSeccionContenedorCrystal(
                      titulo: "Datos de Usuario y Entrega",
                      icono: Icons.badge_outlined,
                      children: [
                        _buildInputCrystal(controller: _nombreController, label: "Nombre Completo"),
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
                            if (value == null || value.isEmpty) return "Este campo es obligatorio";
                            final RegExp regexDireccion = RegExp(r'.+\s+\d+.*$');
                            if (!regexDireccion.hasMatch(value)) {
                              return "Falta la altura en la dirección. Ej: Belgrano 1230";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        DropdownButtonFormField<String>(
                          value: _localidadSeleccionada,
                          dropdownColor: const Color(0xFF0D1224),
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                          decoration: _buildInputStyleCrystal('Seleccionar Localidad / Zona'),
                          selectedItemBuilder: (BuildContext context) {
                            return _mapaZonasCP.keys.map<Widget>((String zona) {
                              return Text(zona, style: const TextStyle(color: Colors.white));
                            }).toList();
                          },
                          items: _mapaZonasCP.keys.map((String zona) {
                            return DropdownMenuItem<String>(
                              value: zona,
                              child: Text(zona, style: const TextStyle(color: Colors.white70, fontSize: 15)),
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

                    const SizedBox(height: 20),

                    // 🔐 TARJETA 2: SEGURIDAD Y CREDENCIALES
                    _buildSeccionContenedorCrystal(
                      titulo: "Seguridad de la Cuenta",
                      icono: Icons.shield_outlined,
                      children: [
                        Text(
                          "Si deseás cambiar tu contraseña de acceso, completá los siguientes campos. De lo contrario, dejalos vacíos.",
                          style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.4), height: 1.3),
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
                            if (_passwordController.text.isNotEmpty && value != _passwordController.text) {
                              return "Las contraseñas ingresadas no coinciden";
                            }
                            return null;
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // Botón Unificado de Guardado Total Azul Zentra
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2F80ED),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 4,
                          shadowColor: const Color(0xFF2F80ED).withOpacity(0.25),
                        ),
                        onPressed: _guardarDatosPerfil,
                        icon: const Icon(Icons.save_as_outlined, color: Colors.white),
                        label: const Text(
                          "Actualizar Perfil Completo",
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24.0),
                      child: Divider(color: Colors.white.withOpacity(0.05), height: 1),
                    ),

                    // Soporte y Difusión
                    const Text("Soporte y Difusión", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.3)),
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
                                color: const Color(0xFF02040A).withOpacity(0.2), // Tinte oscuro fix
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white.withOpacity(0.05), width: 1.1),
                              ),
                              child: const Column(
                                children: [
                                  Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF00D2FF), size: 24),
                                  SizedBox(height: 8),
                                  Text("WhatsApp", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white70)),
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
                                color: const Color(0xFF02040A).withOpacity(0.2), // Tinte oscuro fix
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white.withOpacity(0.05), width: 1.1),
                              ),
                              child: const Column(
                                children: [
                                  Icon(Icons.share_outlined, color: Color(0xFF2F80ED), size: 24),
                                  SizedBox(height: 8),
                                  Text("Compartir Web", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white70)),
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

                    // Botón Cerrar Sesión Estilo Cristal Red Outlined
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.redAccent, width: 1.2),
                          backgroundColor: Colors.red.withOpacity(0.03),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: _cerrarSesion,
                        icon: const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20),
                        label: const Text(
                          "Cerrar Sesión",
                          style: TextStyle(color: Colors.redAccent, fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.3),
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

  // Estructura contenedora Liquid Glass corregida para forzar transparencia web mobile
  Widget _buildSeccionContenedorCrystal({required String titulo, required IconData icono, required List<Widget> children}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF040712).withOpacity(0.35), // Parche maestro para Web Mobile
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
                  Text(titulo, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.3)),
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
      labelStyle: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 14, fontWeight: FontWeight.w500),
      filled: true,
      fillColor: const Color(0xFF040712).withOpacity(0.2), // Fijado fondo oscuro de inputs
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
      validator: validator ?? (value) => value!.isEmpty ? "Este campo es obligatorio" : null,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 14, fontWeight: FontWeight.w500),
        filled: true,
        fillColor: const Color(0xFF040712).withOpacity(0.2), // Fijado fondo oscuro de inputs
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