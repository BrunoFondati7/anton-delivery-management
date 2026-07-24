import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 🚀 Para levantar la sesión activa
import '../../shared/api_service.dart';
import '../controllers/carrito_controller.dart';
import '../../shared/utils/calculador_repartos.dart';
import '../../shared/models/producto.dart'; // Asegura acceso a la entidad
import 'dart:convert'; // 🚀 OBLIGATORIO PARA DECODIFICAR LAS IMÁGENES
import 'package:http/http.dart' as http;

class CarritoScreen extends StatefulWidget {
  const CarritoScreen({super.key});

  @override
  State<CarritoScreen> createState() => _CarritoScreenState();
}

// 🎬 INYECTADO: TickerProviderStateMixin para el motor de Glowings Vivos
class _CarritoScreenState extends State<CarritoScreen> with TickerProviderStateMixin {
  final _observacionesController = TextEditingController(); // Único input manual opcional

  // Datos de envío unificados de la cuenta activa
  String _nombreUsuario = '';
  String _telefonoUsuario = '';
  String _direccionUsuario = '';
  String _cpUsuario = '';
  bool _zonaValida = true; // Por defecto siempre permitimos avanzar

  final _carrito = CarritoController();

  // 🎬 CONTROLADORES DE ANIMACIÓN
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _cargarDatosDeUsuarioAutenticado(); // 🚀 Levanta los datos reales del registro/login

    // 🪐 CONFIGURACIÓN DEL GLOW VIVO (Movimiento sutil de fluidos de fondo)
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
    _observacionesController.dispose();
    _glowController.dispose(); // 🚀 Limpieza de Tickers
    super.dispose();
  }

  // 📂 Lee la sesión persistente buscando todas las variantes posibles de tus flujos
  void _cargarDatosDeUsuarioAutenticado() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      String nombre = prefs.getString('perfil_nombre') ??
          prefs.getString('user_name') ??
          prefs.getString('name') ??
          prefs.getString('nombre') ?? 'CLIENTE REGISTRADO';

      String telefono = prefs.getString('perfil_telefono') ??
          prefs.getString('user_phone') ??
          prefs.getString('phone') ??
          prefs.getString('telefono') ??
          prefs.getString('celular') ?? 'SIN TELÉFONO';

      String direccion = prefs.getString('perfil_direccion') ??
          prefs.getString('user_address') ??
          prefs.getString('address') ??
          prefs.getString('direccion') ?? 'DIRECCIÓN YA CARGADA';

      String cp = prefs.getString('perfil_cp') ??
          prefs.getString('user_cp') ??
          prefs.getString('cp') ??
          prefs.getString('codigo_postal') ?? '1642'; // San Isidro por defecto

      setState(() {
        _nombreUsuario = nombre;
        _telefonoUsuario = telefono;
        _direccionUsuario = direccion;
        _cpUsuario = cp;
      });
    } catch (e) {
      print("Error al recuperar sesión del usuario en el carrito: $e");
    }
  }

  // 🚀 CORRECCIÓN CLAVE: Devuelve el valor MÍNIMO de compra exigido para cada código postal
  double _obtenerMinimoCompraZona() {
    switch (_cpUsuario.trim()) {
      case '1642': // San Isidro
        return 25000.0;
      case '1643': // Beccar
        return 30000.0;
      case '1641': // Acassuso
      case '1640': // Martínez
        return 35000.0;
      default:
        return 25000.0; // Resguardo base
    }
  }

  // 🚀 Despacha el pedido directo a Spring Boot y al canal de Telegram de los operarios
  void _confirmarYDespacharPedido() async {
    final proximoReparto = CalculadorRepartos.obtenerProximoReparto();

    List<Map<String, dynamic>> listaItems = _carrito.items.value.map((item) => {
      'codigo': item.producto.codigo,
      'nombre': item.producto.nombre,
      'precio': item.producto.precio,
      'cantidad': item.cantidad,
    }).toList();

    Map<String, dynamic> pedidoPayload = {
      'nombre': _nombreUsuario.trim(),
      'telefono': _telefonoUsuario.trim(),
      'direccion': _direccionUsuario.trim(),
      'codigoPostal': _cpUsuario.trim(),
      'repartoEstimado': '${proximoReparto.diaEntrega} (${proximoReparto.franjaHoraria})',
      'total': _carrito.total,
      'observaciones': _observacionesController.text.trim().isEmpty ? 'NINGUNA' : _observacionesController.text.trim(),
      'items': listaItems,
    };

    // New dialog configuration avoiding white canvas glitch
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

      // Modal estético Premium de éxito total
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
            title: const Row(
              children: [
                Text('¡Pedido Confirmado! 📦', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
              ],
            ),
            content: Text(
              'La orden se derivó al área de preparación en la forrajería.',
              style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Cierra modal
                  Navigator.pop(context); // Vuelve al menú principal sin trabas
                },
                child: const Text('Aceptar', style: TextStyle(color: Color(0xFF00D2FF), fontWeight: FontWeight.bold)),
              )
            ],
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error crítico de red: No se pudo despachar la comanda al servidor.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final proximoReparto = CalculadorRepartos.obtenerProximoReparto();

    return Scaffold(
      backgroundColor: const Color(0xFF02040A), // 🌙 Base unificada ultra oscura para evitar redibujados web
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Tu Carrito", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5)),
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
          // 🪐 GLOW VIVO 1: Orbe Violeta superior derecho tiñe los ítems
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

          // 🪐 GLOW VIVO 2: Orbe Azul Eléctrico central/inferior impulsa el checkout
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

          // CAPA DE CONTENIDO
          SafeArea(
            child: ValueListenableBuilder(
              valueListenable: _carrito.items,
              builder: (context, items, child) {
                if (items.isEmpty) {
                  return Center(
                      child: Text(
                          "El carrito está vacío",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.white.withOpacity(0.4))
                      )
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
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Datos de Entrega", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(height: 14),

                          // Resumen de la cuenta activa en Vidrio Líquido
                          _buildTarjetaCrystal(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.person_outline, size: 18, color: Color(0xFF00D2FF)),
                                      const SizedBox(width: 8),
                                      Text(_nombreUsuario, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      const Icon(Icons.phone_android_outlined, size: 18, color: Colors.white60),
                                      const SizedBox(width: 8),
                                      Text(_telefonoUsuario, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: Colors.white.withOpacity(0.45))),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.location_on_outlined, size: 18, color: Colors.white60),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          "$_direccionUsuario (CP $_cpUsuario)",
                                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.white.withOpacity(0.65)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          _buildInputCrystal(controller: _observacionesController, label: "Instrucciones para el repartidor (Opcional)", maxLines: 2),
                          const SizedBox(height: 18),

                          // Próximo Reparto Cristalizado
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
                          const SizedBox(height: 24),

                          // Validamos en vivo con botón premium azul Zentra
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
                                    backgroundColor: alcanzaElMinimo ? const Color(0xFF2F80ED) : Colors.white.withOpacity(0.04),
                                    disabledBackgroundColor: Colors.white.withOpacity(0.02),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: alcanzaElMinimo ? BorderSide.none : BorderSide(color: Colors.white.withOpacity(0.05)),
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
                                        letterSpacing: 0.5
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 30),
                        ],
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

  // 🔥 EL FIX MAESTRO PARA EL CELULAR: Reemplaza la base blanca traslúcida por un tinte oscuro real con BackdropFilter estable
  Widget _buildTarjetaCrystal({required Widget child, double radio = 20}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF040712).withOpacity(0.35), // Fuerza la transparencia web en smartphones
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
          String textoLimpio = response.body.replaceAll('"', '').trim();
          return textoLimpio;
        }
      } catch (e) {
        print("Error al recuperar miniatura en carrito: $e");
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
                            errorBuilder: (context, error, stackTrace) => Icon(Icons.broken_image_rounded, size: 22, color: Colors.white.withOpacity(0.3)),
                          );
                        } catch (e) {
                          return Icon(Icons.broken_image_rounded, size: 22, color: Colors.white.withOpacity(0.3));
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
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13, letterSpacing: 0.3),
                    ),
                    const SizedBox(height: 4),
                    Text("\$${item.producto.precio.toStringAsFixed(0)} c/u", style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12, fontWeight: FontWeight.w500)),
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
                      onPressed: () => _carrito.removerProducto(item.producto)
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    child: Text("${item.cantidad}", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                  IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(Icons.add_circle_outline, color: Color(0xFF00D2FF), size: 22),
                      onPressed: () => _carrito.agregarProducto(item.producto)
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputCrystal({required TextEditingController controller, required String label, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 14, fontWeight: FontWeight.w500),
        filled: true,
        fillColor: const Color(0xFF040712).withOpacity(0.2), // Tinte oscuro para estabilizar inputs en web mobile
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.06), width: 1.2)
        ),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF2F80ED), width: 1.8)
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      ),
    );
  }
}