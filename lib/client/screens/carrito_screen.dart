import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 🚀 Para levantar la sesión activa
import '../../shared/api_service.dart';
import '../controllers/carrito_controller.dart';
import '../../shared/utils/calculador_repartos.dart';

class CarritoScreen extends StatefulWidget {
  const CarritoScreen({super.key});

  @override
  State<CarritoScreen> createState() => _CarritoScreenState();
}

class _CarritoScreenState extends State<CarritoScreen> {
  final _observacionesController = TextEditingController(); // Único input manual opcional

  // Datos de envío unificados de la cuenta activa
  String _nombreUsuario = '';
  String _telefonoUsuario = '';
  String _direccionUsuario = '';
  String _cpUsuario = '';
  bool _zonaValida = true; // Por defecto siempre permitimos avanzar

  final _carrito = CarritoController();

  @override
  void initState() {
    super.initState();
    _cargarDatosDeUsuarioAutenticado(); // 🚀 Levanta los datos reales del registro/login
  }

  // 📂 Lee la sesión persistente buscando todas las variantes posibles de tus flujos
  void _cargarDatosDeUsuarioAutenticado() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 🕵️‍♂️ Buscamos el nombre con todas las combinaciones que maneja tu app
      String nombre = prefs.getString('perfil_nombre') ??
          prefs.getString('user_name') ??
          prefs.getString('name') ??
          prefs.getString('nombre') ?? 'CLIENTE REGISTRADO';

      // 📞 ACÁ ESTÁ EL CAMBIO: Sumamos 'user_phone', 'phone', 'telefono' y 'perfil_telefono'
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

  // 🚀 Despacha el pedido directo a Spring Boot y al canal de Telegram de los operarios
  void _confirmarYDespacharPedido() async {
    final proximoReparto = CalculadorRepartos.obtenerProximoReparto();

    // 1. Mapeamos los productos observables del carrito
    List<Map<String, dynamic>> listaItems = _carrito.items.value.map((item) => {
      'codigo': item.producto.codigo,
      'nombre': item.producto.nombre,
      'precio': item.producto.precio,
      'cantidad': item.cantidad,
    }).toList();

    // 2. Armamos el Payload con la info del usuario y las notas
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

    // 3. Pantalla de espera minimalista
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Color(0xff008f7a)),
      ),
    );

    // 4. Petición HTTP al backend
    bool enviado = await ApiService.despacharPedidoAJava(pedidoPayload);

    if (!mounted) return;
    Navigator.pop(context); // Quita el spinner de carga

    if (enviado) {
      _carrito.limpiarCarrito();

      // Modal estético de éxito total
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          backgroundColor: const Color(0xfff8f9fa),
          title: const Text('¡Pedido Confirmado! 📦', style: TextStyle(color: Color(0xff0d1b2a), fontWeight: FontWeight.bold)),
          content: const Text('La orden se derivó al área de preparación.', style: TextStyle(color: Color(0xff2d3748))),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Cierra modal
                Navigator.pop(context); // Vuelve al menú principal sin trabas
              },
              child: const Text('Aceptar', style: TextStyle(color: Color(0xff008f7a), fontWeight: FontWeight.bold)),
            )
          ],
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
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Tu Carrito", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xff0d1b2a), letterSpacing: 0.5)),
        backgroundColor: Colors.white.withOpacity(0.15),
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(color: Colors.transparent),
          ),
        ),
        iconTheme: const IconThemeData(color: Color(0xff0d1b2a)),
      ),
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
          child: ValueListenableBuilder(
            valueListenable: _carrito.items,
            builder: (context, items, child) {
              if (items.isEmpty) {
                return const Center(
                    child: Text(
                        "El carrito está vacío",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Color(0xff0d1b2a))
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
                        const Text("Datos de Entrega", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xff0d1b2a))),
                        const SizedBox(height: 14),

                        // 📦 RESUMEN CRYSTAL DIRECTO DE LA CUENTA DEL USUARIO
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xff0d1b2a).withOpacity(0.12), width: 1.5),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.person_outline, size: 18, color: Color(0xff0d1b2a)),
                                  const SizedBox(width: 8),
                                  Text(_nombreUsuario, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xff0d1b2a))),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.phone_android_outlined, size: 18, color: Color(0xff0d1b2a)),
                                  const SizedBox(width: 8),
                                  Text(_telefonoUsuario, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: const Color(0xff2d3748).withOpacity(0.8))),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.location_on_outlined, size: 18, color: Color(0xff0d1b2a)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "$_direccionUsuario (CP $_cpUsuario)",
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xff2d3748)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Notas rápidas de envío (Opcional - Único input manual libre)
                        _buildInputCrystal(controller: _observacionesController, label: "Instrucciones para el repartidor (Opcional)", maxLines: 2),
                        const SizedBox(height: 16),

                        // Próximo Reparto
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.35),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xff0d1b2a).withOpacity(0.1))
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.local_shipping_outlined, color: Color(0xff061a37), size: 22),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  "Llega en el reparto de: ${proximoReparto.diaEntrega} (${proximoReparto.franjaHoraria})",
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xff061a37)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Botón de Confirmación Siempre Listo para Enviar
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff061a37),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                              elevation: 2,
                            ),
                            onPressed: _confirmarYDespacharPedido, // Desbloqueado 100% de fábrica
                            child: Text(
                                "Confirmar y Enviar Pedido (\$${_carrito.total.toStringAsFixed(0)})",
                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.3)
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                      ],
                    ),
                  );

                  if (esPantallaAncha) {
                    return Row(
                      children: [
                        Expanded(flex: 5, child: seccionLista),
                        const VerticalDivider(width: 1, color: Colors.black12),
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
      ),
    );
  }

  Widget _buildItemCrystal(ItemCarrito item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.25),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xff0d1b2a).withOpacity(0.12), width: 1.5)
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.producto.nombre, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xff0d1b2a), fontSize: 14)),
                const SizedBox(height: 3),
                Text("\$${item.producto.precio.toStringAsFixed(0)} c/u", style: TextStyle(color: const Color(0xff0d1b2a).withOpacity(0.6), fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                  icon: const Icon(Icons.remove_circle_outline, color: Color(0xff061a37), size: 22),
                  onPressed: () => _carrito.removerProducto(item.producto)
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text("${item.cantidad}", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff0d1b2a))),
              ),
              IconButton(
                  icon: const Icon(Icons.add_circle_outline, color: Color(0xff061a37), size: 22),
                  onPressed: () => _carrito.agregarProducto(item.producto)
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildInputCrystal({
    required TextEditingController controller,
    required String label,
    int maxLines = 1
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: Color(0xff0d1b2a), fontSize: 15, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: const Color(0xff0d1b2a).withOpacity(0.6), fontSize: 14, fontWeight: FontWeight.w500),
        filled: true,
        fillColor: Colors.white.withOpacity(0.3),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: const Color(0xff0d1b2a).withOpacity(0.12), width: 1.5)
        ),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xff008f7a), width: 2)
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      ),
    );
  }
}