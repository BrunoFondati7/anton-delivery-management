import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MiPerfilScreen extends StatefulWidget {
  const MiPerfilScreen({super.key});

  @override
  State<MiPerfilScreen> createState() => _MiPerfilScreenState();
}

class _MiPerfilScreenState extends State<MiPerfilScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _direccionController = TextEditingController();
  final _cpController = TextEditingController();

  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarDatosPerfil();
  }

  // 📂 Lee los datos guardados en el disco local apenas abre la pantalla
  void _cargarDatosPerfil() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _nombreController.text = prefs.getString('perfil_nombre') ?? '';
        _telefonoController.text = prefs.getString('perfil_telefono') ?? '';
        _direccionController.text = prefs.getString('perfil_direccion') ?? '';
        _cpController.text = prefs.getString('perfil_cp') ?? '';
        _cargando = false;
      });
    } catch (e) {
      print("Error al cargar el perfil local: $e");
      setState(() => _cargando = false);
    }
  }

  // 💾 Guarda los datos de forma permanente para el auto-completado del Carrito
  void _guardarDatosPerfil() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _cargando = true);
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('perfil_nombre', _nombreController.text.trim());
    await prefs.setString('perfil_telefono', _telefonoController.text.trim());
    await prefs.setString('perfil_direccion', _direccionController.text.trim());
    await prefs.setString('perfil_cp', _cpController.text.trim());

    setState(() => _cargando = false);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('¡Datos de entrega guardados correctamente! 💾'),
        backgroundColor: Color(0xff008f7a),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xffbfe3f1),
              Color(0xfff8f9fa),
              Color(0xffa1c4fd),
            ],
          ),
        ),
        child: SafeArea(
          child: _cargando
              ? const Center(child: CircularProgressIndicator(color: Color(0xff008f7a)))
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
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.3),
                          border: Border.all(color: const Color(0xff0d1b2a).withOpacity(0.15)),
                        ),
                        child: const Icon(Icons.person_pin, size: 36, color: Color(0xff061a37)),
                      ),
                      const SizedBox(width: 16),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Mi Perfil",
                            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xff0d1b2a)),
                          ),
                          Text(
                            "Configurá tus datos de envío habituales",
                            style: TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.0),
                    child: Divider(color: Colors.black12, height: 1),
                  ),

                  const Text(
                    "Datos Predeterminados de Envío",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff0d1b2a)),
                  ),
                  const SizedBox(height: 16),

                  _buildInputCrystal(controller: _nombreController, label: "Nombre Completo"),
                  const SizedBox(height: 14),
                  _buildInputCrystal(controller: _telefonoController, label: "Teléfono de Contacto / WhatsApp", keyboardType: TextInputType.phone),
                  const SizedBox(height: 14),
                  _buildInputCrystal(controller: _direccionController, label: "Dirección de Entrega (Calle y Altura)"),
                  const SizedBox(height: 14),

                  // Validación Geográfica idéntica a tu Carrito
                  _buildInputCrystal(
                    controller: _cpController,
                    label: "Código Postal",
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value != "1640" && value != "1641" && value != "1642" && value != "1643") {
                        return "Zonas operativas: Martínez, Acassuso, San Isidro o Beccar";
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 30),

                  // Botón de Guardado
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff061a37),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        elevation: 2,
                      ),
                      onPressed: _guardarDatosPerfil,
                      icon: const Icon(Icons.save_as_outlined, color: Colors.white),
                      label: const Text(
                        "Guardar Datos de Envío",
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputCrystal({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Color(0xff0d1b2a), fontSize: 15, fontWeight: FontWeight.w500),
      validator: validator ?? (value) => value!.isEmpty ? "Este campo es obligatorio" : null,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: const Color(0xff0d1b2a).withOpacity(0.6), fontSize: 14, fontWeight: FontWeight.w500),
        filled: true,
        fillColor: Colors.white.withOpacity(0.3),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: const Color(0xff0d1b2a).withOpacity(0.12), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xff008f7a), width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      ),
    );
  }
}