import 'dart:ui';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../../shared/api_service.dart';
import '../controllers/carrito_controller.dart';
import '../../shared/utils/calculador_repartos.dart';
import '../../shared/models/producto.dart';

class CarritoScreen extends StatefulWidget {
  const CarritoScreen({super.key});

  @override
  State<CarritoScreen> createState() => _CarritoScreenState();
}

class _CarritoScreenState extends State<CarritoScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _nombreController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _direccionController = TextEditingController();
  final _cpController = TextEditingController(text: '1642');
  final _observacionesController = TextEditingController();

  String _cpSeleccionado = '1642';
  final _carrito = CarritoController();

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _cargarDatosPreviosSiExisten();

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
    _cpController.dispose();
    _observacionesController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  // 📂 Si el cliente ya compró antes o tiene datos guardados, los precargamos; si no, quedan listos para completar
  Future<void> _cargarDatosPreviosSiExisten() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      String nombre = prefs.getString('perfil_nombre') ??
          prefs.getString('user_name') ??
          prefs.getString('name') ??
          prefs.getString('nombre') ??
          '';

      String telefono = prefs.getString('perfil_telefono') ??
          prefs.getString('user_phone') ??
          prefs.getString('phone') ??
          prefs.getString('telefono') ??
          prefs.getString('celular') ??
          '';

      String direccion = prefs.getString('perfil_direccion') ??
          prefs.getString('user_address') ??
          prefs.getString('address') ??
          prefs.getString('direccion') ??
          '';

      String cp = prefs.getString('perfil_cp') ??
          prefs.getString('user_cp') ??
          prefs.getString('cp') ??
          prefs.getString('codigo_postal') ??
          '1642';

      if (nombre.toUpperCase() == 'CLIENTE REGISTRADO' || nombre.toUpperCase() == 'CLIENTE') {
        nombre = '';
      }
      if (telefono.toUpperCase() == 'SIN TELÉFONO') {
        telefono = '';
      }
      if (direccion.toUpperCase() == 'DIRECCIÓN YA CARGADA' ||
          direccion.toUpperCase() == 'DIRECCIÓN NO ESPECIFICADA') {
        direccion = '';
      }

      if (!mounted) return;
      setState(() {
        _nombreController.text = nombre;
        _telefonoController.text = telefono;
        _direccionController.text = direccion;
        _cpSeleccionado = ['1642', '1643', '1641', '1640'].contains(cp.trim()) ? cp.trim() : '1642';
        _cpController.text = cp.trim().isEmpty ? '1642' : cp.trim();
      });
    } catch (e) {
      debugPrint("Error al recuperar datos previos en el carrito: $e");
    }
  }

  // 💾 Guarda los datos del formulario para que queden recordados en próximas compras
  Future<void> _guardarDatosEnvioLocalmente({
    required String nombre,
    required String telefono,
    required String direccion,
    required String cp,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('perfil_nombre', nombre);
      await prefs.setString('user_name', nombre);
      await prefs.setString('perfil_telefono', telefono);
      await prefs.setString('user_phone', telefono);
      await prefs.setString('perfil_direccion', direccion);
      await prefs.setString('user_address', direccion);
      await prefs.setString('perfil_cp', cp);
      await prefs.setString('user_cp', cp);
    } catch (e) {
      debugPrint("Error guardando datos de envío: $e");
    }
  }

  double _obtenerMinimoCompraZona() {
    switch (_cpController.text.trim()) {
      case '1642': // San Isidro
        return 25000.0;
      case '1643': // Beccar
        return 30000.0;
      case '1641': // Acassuso
      case '1640': // Martínez
        return 35000.0;
      default:
        return 25000.0;
    }
  }

  String _nombreZonaPorCP(String cp) {
    switch (cp.trim()) {
      case '1642':
        return 'San Isidro (1642)';
      case '1643':
        return 'Beccar (1643)';
      case '1641':
        return 'Acassuso (1641)';
      case '1640':
        return 'Martínez (1640)';
      default:
        return 'CP ${cp.trim()}';
    }
  }

  void _confirmarYDespacharPedido() async {
    final esValido = _formKey.currentState?.validate() ?? false;
    if (!esValido) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Completá tu nombre, teléfono y dirección de entrega para enviar el pedido.'),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    final nombre = _nombreController.text.trim();
    final telefono = _telefonoController.text.trim();
    final direccion = _direccionController.text.trim();
    final cp = _cpController.text.trim().isEmpty ? '1642' : _cpController.text.trim();

    await _guardarDatosEnvioLocalmente(
      nombre: nombre,
      telefono: telefono,
      direccion: direccion,
      cp: cp,
    );

    final proximoReparto = CalculadorRepartos.obtenerProximoReparto();

    final listaItems = _carrito.items.value
        .map((item) => <String, dynamic>{
      'codigo': item.producto.codigo,
      'nombre': item.producto.nombre,
      'precio': item.producto.precio,
      'cantidad': item.cantidad,
    })
        .toList();

    final pedidoPayload = <String, dynamic>{
      'nombre': nombre,
      'telefono': telefono,
      'direccion': direccion,
      'codigoPostal': cp,
      'repartoEstimado': '${proximoReparto.diaEntrega} (${proximoReparto.franjaHoraria})',
      'total': _carrito.total,
      'observaciones': _observacionesController.text.trim().isEmpty
          ? 'NINGUNA'
          : _observacionesController.text.trim(),
      'items': listaItems,
    };

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: const Center(
          child: CircularProgressIndicator(color: Color(0xFF2F80ED)),
        ),
      ),
    );

    bool enviado = await ApiService.despacharPedidoAJava(pedidoPayload);

    if (!mounted) return;
    Navigator.pop(context); // Quita el spinner de carga

    if (enviado) {
      _carrito.limpiarCarrito();

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: AlertDialog(
            backgroundColor: const Color(0xFF0D1224),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: Colors.white.withOpacity(0.08), width: 1.1),
            ),
            title: const Text(
              '¡Pedido Confirmado! 📦',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
            content: Text(
              'Enviaremos tu pedido a $direccion (${_nombreZonaPorCP(cp)}) en el reparto de ${proximoReparto.diaEntrega} (${proximoReparto.franjaHoraria}).',
              style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Cierra modal
                  Navigator.pop(context); // Vuelve al menú principal
                },
                child: const Text(
                  'Aceptar',
                  style: TextStyle(color: Color(0xFF00D2FF), fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error de red: No se pudo despachar el pedido al servidor.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final proximoReparto = CalculadorRepartos.obtenerProximoReparto();

    return Scaffold(
      backgroundColor: const Color(0xFF02040A),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          "Tu Carrito",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
        ),
        backgroundColor: Colors.white.withOpacity(0.01),
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(color: Colors.transparent),
          ),
        ),
        shape: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05), width: 1)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          Positioned(
            top: -60,
            right: -60,
            child: ScaleTransition(
              scale: _glowAnimation,
              child: Container(
                width: 380,
                height: 380,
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
            bottom: -40,
            left: -80,
            child: ScaleTransition(
              scale: _glowAnimation,
              child: Container(
                width: 420,
                height: 420,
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
          SafeArea(
            child: ValueListenableBuilder(
              valueListenable: _carrito.items,
              builder: (context, items, child) {
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      "El carrito está vacío",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withOpacity(0.4),
                      ),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    bool esPantallaAncha = constraints.maxWidth > 850;

                    Widget seccionLista = ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: items.length,
                      itemBuilder: (context, index) => _buildItemCrystal(items[index]),
                    );

                    Widget seccionDatosConfirmacion = SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Completá tus datos de envío",
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "No necesitás crear cuenta para pedir.",
                              style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.5)),
                            ),
                            const SizedBox(height: 16),

                            _buildInputCrystal(
                              controller: _nombreController,
                              label: "Nombre y apellido *",
                              prefixIcon: Icons.person_outline,
                              validator: (val) =>
                              (val == null || val.trim().isEmpty) ? 'Ingresá tu nombre' : null,
                            ),
                            const SizedBox(height: 12),

                            _buildInputCrystal(
                              controller: _telefonoController,
                              label: "Teléfono / WhatsApp *",
                              prefixIcon: Icons.phone_android_outlined,
                              keyboardType: TextInputType.phone,
                              validator: (val) => (val == null || val.trim().length < 6)
                                  ? 'Ingresá un teléfono de contacto'
                                  : null,
                            ),
                            const SizedBox(height: 12),

                            _buildInputCrystal(
                              controller: _direccionController,
                              label: "Calle y altura (ej. Av. Santa Fe 1234, piso/depto) *",
                              prefixIcon: Icons.location_on_outlined,
                              validator: (val) =>
                              (val == null || val.trim().length < 4) ? 'Ingresá la dirección' : null,
                            ),
                            const SizedBox(height: 12),

                            DropdownButtonFormField<String>(
                              value: _cpSeleccionado,
                              dropdownColor: const Color(0xFF0D1224),
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                              decoration: InputDecoration(
                                labelText: "Localidad / Código Postal",
                                labelStyle: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 14),
                                prefixIcon: const Icon(Icons.map_outlined, color: Color(0xFF00D2FF), size: 20),
                                filled: true,
                                fillColor: const Color(0xFF040712).withOpacity(0.25),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(color: Colors.white.withOpacity(0.08), width: 1.2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(color: Color(0xFF2F80ED), width: 1.8),
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              ),
                              items: const [
                                DropdownMenuItem(value: '1642', child: Text('San Isidro (CP 1642) — Mín. \$25.000')),
                                DropdownMenuItem(value: '1643', child: Text('Beccar (CP 1643) — Mín. \$30.000')),
                                DropdownMenuItem(value: '1641', child: Text('Acassuso (CP 1641) — Mín. \$35.000')),
                                DropdownMenuItem(value: '1640', child: Text('Martínez (CP 1640) — Mín. \$35.000')),
                              ],
                              onChanged: (nuevoCp) {
                                if (nuevoCp != null) {
                                  setState(() {
                                    _cpSeleccionado = nuevoCp;
                                    _cpController.text = nuevoCp;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 12),

                            _buildInputCrystal(
                              controller: _observacionesController,
                              label: "Instrucciones para el repartidor (Opcional)",
                              prefixIcon: Icons.notes_outlined,
                              maxLines: 2,
                            ),
                            const SizedBox(height: 16),

                            _buildTarjetaCrystal(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    const Icon(Icons.local_shipping_outlined, color: Color(0xFF00D2FF), size: 22),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        "Llega en el reparto de: ${proximoReparto.diaEntrega} (${proximoReparto.franjaHoraria})",
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),

                            Builder(
                              builder: (context) {
                                final minimoRequerido = _obtenerMinimoCompraZona();
                                final alcanzaElMinimo = _carrito.total >= minimoRequerido;
                                final faltaParaElMinimo = minimoRequerido - _carrito.total;

                                return SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: alcanzaElMinimo
                                          ? const Color(0xFF2F80ED)
                                          : Colors.white.withOpacity(0.04),
                                      disabledBackgroundColor: Colors.white.withOpacity(0.02),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        side: alcanzaElMinimo
                                            ? BorderSide.none
                                            : BorderSide(color: Colors.white.withOpacity(0.05)),
                                      ),
                                      elevation: alcanzaElMinimo ? 4 : 0,
                                      shadowColor: const Color(0xFF2F80ED).withOpacity(0.25),
                                    ),
                                    onPressed: alcanzaElMinimo ? _confirmarYDespacharPedido : null,
                                    child: Text(
                                      alcanzaElMinimo
                                          ? "Confirmar y Enviar Pedido (\$${_carrito.total.toStringAsFixed(0)})"
                                          : "Mínimo de compra: \$${minimoRequerido.toStringAsFixed(0)} (Faltan \$${faltaParaElMinimo.toStringAsFixed(0)})",
                                      style: TextStyle(
                                        color: alcanzaElMinimo ? Colors.white : Colors.white.withOpacity(0.25),
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 30),
                          ],
                        ),
                      ),
                    );

                    if (esPantallaAncha) {
                      return Row(
                        children: [
                          Expanded(flex: 5, child: seccionLista),
                          VerticalDivider(width: 1, color: Colors.white.withOpacity(0.04)),
                          Expanded(flex: 5, child: seccionDatosConfirmacion),
                        ],
                      );
                    } else {
                      return Column(
                        children: [
                          Expanded(flex: 2, child: seccionLista),
                          Expanded(flex: 3, child: seccionDatosConfirmacion),
                        ],
                      );
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTarjetaCrystal({required Widget child, double radio = 20}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF040712).withOpacity(0.35),
            borderRadius: BorderRadius.circular(radio),
            border: Border.all(color: Colors.white.withOpacity(0.05), width: 1.0),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildItemCrystal(ItemCarrito item) {
    String codigoProd = item.producto.codigo.trim();

    Future<String?> obtenerMiniaturaBase64(String cod) async {
      try {
        final url = Uri.parse('https://forrajeria-anton-backend.onrender.com/api/productos/$cod/foto');
        final response = await http.get(url);
        if (response.statusCode == 200 && response.body.isNotEmpty) {
          return response.body.replaceAll('"', '').trim();
        }
      } catch (e) {
        debugPrint("Error al recuperar miniatura en carrito: $e");
      }
      return null;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: _buildTarjetaCrystal(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.03),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: FutureBuilder<String?>(
                    future: obtenerMiniaturaBase64(codigoProd),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF00D2FF)),
                          ),
                        );
                      }

                      if (snapshot.hasData && snapshot.data != null) {
                        try {
                          return Image.memory(
                            base64Decode(snapshot.data!),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.broken_image_rounded,
                              size: 22,
                              color: Colors.white.withOpacity(0.3),
                            ),
                          );
                        } catch (e) {
                          return Icon(
                            Icons.broken_image_rounded,
                            size: 22,
                            color: Colors.white.withOpacity(0.3),
                          );
                        }
                      }
                      return Icon(Icons.pets_rounded, size: 22, color: Colors.white.withOpacity(0.4));
                    },
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.producto.nombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 13,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "\$${item.producto.precio.toStringAsFixed(0)} c/u",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.4),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                children: [
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: Icon(Icons.remove_circle_outline, color: Colors.white.withOpacity(0.35), size: 22),
                    onPressed: () => _carrito.removerProducto(item.producto),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    child: Text(
                      "${item.cantidad}",
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.add_circle_outline, color: Color(0xFF00D2FF), size: 22),
                    onPressed: () => _carrito.agregarProducto(item.producto),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputCrystal({
    required TextEditingController controller,
    required String label,
    IconData? prefixIcon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 14, fontWeight: FontWeight.w500),
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: const Color(0xFF00D2FF), size: 20) : null,
        filled: true,
        fillColor: const Color(0xFF040712).withOpacity(0.25),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.08), width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF2F80ED), width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.orangeAccent, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.orangeAccent, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      ),
    );
  }
}