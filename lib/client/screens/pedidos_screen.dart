import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../shared/api_service.dart';
import '../../shared/models/producto.dart'; //
import '../controllers/carrito_controller.dart';

class PedidosScreen extends StatefulWidget {
  const PedidosScreen({super.key});

  @override
  State<PedidosScreen> createState() => _PedidosScreenState();
}

class _PedidosScreenState extends State<PedidosScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _filtroBusqueda = "";
  List<dynamic> _pedidosCompletos = [];
  late Future<List<dynamic>> _futurePedidos;

  @override
  void initState() {
    super.initState();
    _futurePedidos = ApiService.obtenerHistorialPedidos(); // Consulta directa a Postgres
  }

  Future<void> _refrescarHistorial() async {
    setState(() {
      _futurePedidos = ApiService.obtenerHistorialPedidos();
    });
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. CABECERA CON LOGO INTERNO Y TÍTULO
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.3),
                        border: Border.all(color: const Color(0xff0d1b2a).withOpacity(0.15)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(25),
                        child: Image.asset(
                          'assets/logo_anton.png', // Tu ovejero alemán
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const Icon(Icons.pets, color: Color(0xff061a37)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Text(
                      "Mis Compras", // 👈 Nombre más comercial y directo para el cliente
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Color(0xff0d1b2a),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),

              // 2. BARRA DE BÚSQUEDA
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xff0d1b2a).withOpacity(0.12), width: 1.5),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _filtroBusqueda = value.toLowerCase().trim();
                      });
                    },
                    style: const TextStyle(color: Color(0xff0d1b2a), fontWeight: FontWeight.w500),
                    decoration: InputDecoration(
                      hintText: "Buscar por dirección o fecha...",
                      hintStyle: TextStyle(color: const Color(0xff0d1b2a).withOpacity(0.4)),
                      prefixIcon: const Icon(Icons.search, color: Color(0xff061a37)),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 3. LISTADO HISTÓRICO SIMPLE DESDE POSTGRES
              // Eliminamos toda la lógica de filtrado por estados de entrega complejos
              Expanded(
                child: RefreshIndicator(
                  color: const Color(0xff008f7a),
                  onRefresh: _refrescarHistorial,
                  child: FutureBuilder<List<dynamic>>(
                    future: _futurePedidos,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: Color(0xff008f7a)));
                      }

                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return _buildEstadoVacio();
                      }

                      _pedidosCompletos = snapshot.data!;

                      List<dynamic> pedidosFiltrados = _pedidosCompletos.where((pedido) {
                        String direccion = (pedido['direccion'] ?? '').toString().toLowerCase();
                        String fecha = (pedido['fechaCreacion'] ?? '').toString().toLowerCase();
                        return direccion.contains(_filtroBusqueda) || fecha.contains(_filtroBusqueda);
                      }).toList();

                      if (pedidosFiltrados.isEmpty) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 100),
                            Center(
                              child: Text(
                                "No se encontraron coincidencias.",
                                style: TextStyle(color: Color(0xff0d1b2a), fontSize: 15, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        );
                      }

                      return ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                        itemCount: pedidosFiltrados.length,
                        itemBuilder: (context, index) {
                          return _buildTarjetaPedidoSimpleCrystal(pedidosFiltrados[index]);
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Tarjeta Crystal limpia enfocada en Re-compra rápida (Sin datos de estado logístico)
  Widget _buildTarjetaPedidoSimpleCrystal(Map<String, dynamic> pedido) {
    String direccion = pedido['direccion'] ?? 'Retiro por Local';
    double total = (pedido['total'] ?? 0.0).toDouble();

    String fechaFormateada = "Fecha no disponible";
    if (pedido['fechaCreacion'] != null) {
      try {
        DateTime fecha = DateTime.parse(pedido['fechaCreacion']);
        fechaFormateada = DateFormat('dd/MM/yyyy').format(fecha);
      } catch (e) {
        fechaFormateada = pedido['fechaCreacion'].toString().substring(0, 10);
      }
    }

    int cantProductos = 0;
    if (pedido['items'] != null) {
      cantProductos = (pedido['items'] as List).fold(0, (sum, item) => sum + _parseInt(item['cantidad'].toString()));
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xff0d1b2a).withOpacity(0.14), width: 1.8),
            ),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        direccion,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff0d1b2a)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      fechaFormateada,
                      style: TextStyle(fontSize: 13, color: const Color(0xff0d1b2a).withOpacity(0.6), fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "$cantProductos ${cantProductos == 1 ? 'producto' : 'productos'}",
                      style: TextStyle(fontSize: 14, color: const Color(0xff0d1b2a).withOpacity(0.65), fontWeight: FontWeight.w500),
                    ),
                    Text(
                      '\$${total.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xff0d1b2a)),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.0),
                  child: Divider(color: Colors.black12, height: 1),
                ),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xff061a37), width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _mostrarDetallePedidoModal(context, pedido),
                          child: const Text("Ver detalle", style: TextStyle(color: Color(0xff061a37), fontWeight: FontWeight.bold, fontSize: 14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff061a37),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          onPressed: () => _clonarPedidoAlCarritoInteligente(pedido), // Sincroniza códigos viejos con precios de hoy
                          child: const Text("Repetir compra", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEstadoVacio() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const [
        SizedBox(height: 150),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.assignment_outlined, size: 48, color: Color(0xff061a37)),
              SizedBox(height: 12),
              Text(
                "Aún no tienes compras registradas",
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: Color(0xff0d1b2a)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _clonarPedidoAlCarritoInteligente(Map<String, dynamic> pedido) async {
    if (pedido['items'] == null) return;

    List<dynamic> itemsHistoricos = pedido['items'];
    final carrito = CarritoController();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Actualizando precios de los productos... 🔄'), duration: Duration(seconds: 1)),
    );

    try {
      List<dynamic> catalogoVigenteJson = await ApiService.buscarProductos("");

      for (var itemHist in itemsHistoricos) {
        String codigoHist = itemHist['producto_codigo'] ?? itemHist['codigo'] ?? '';
        int cantidadHist = _parseInt(itemHist['cantidad'].toString());

        var productoActualJson = catalogoVigenteJson.firstWhere(
              (p) => (p['codigo'] ?? '').toString().trim() == codigoHist.trim(),
          orElse: () => null,
        );

        if (productoActualJson != null) {
          Producto productoActualizado = Producto(
            codigo: codigoHist,
            nombre: productoActualJson['nombre'] ?? itemHist['producto_nombre'] ?? 'Producto',
            precio: (productoActualJson['precio'] ?? 0.0).toDouble(), // Mapea el precio actual del servidor
            familia: productoActualJson['familia'] ?? 'VARIOS',
          );

          for (int i = 0; i < cantidadHist; i++) {
            carrito.agregarProducto(productoActualizado);
          }
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Agregados al carrito con precios actualizados! 🛒'), backgroundColor: Color(0xff008f7a)),
      );
    } catch (e) {
      print("Error al sincronizar precios: $e");
    }
  }

  void _mostrarDetallePedidoModal(BuildContext context, Map<String, dynamic> pedido) {
    List<dynamic> items = pedido['items'] ?? [];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ClipRRect(
          borderRadius: const BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(
              color: Colors.white.withOpacity(0.85),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Detalle de la compra", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xff0d1b2a))),
                  const SizedBox(height: 14),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (context, idx) {
                        final item = items[idx];
                        double precioItem = (item['precio_unitario'] ?? item['precio'] ?? 0.0).toDouble();
                        int cantItem = _parseInt(item['cantidad'].toString());
                        String nombreItem = item['producto_nombre'] ?? item['nombre'] ?? 'Producto';

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("${cantItem}x $nombreItem", style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xff0d1b2a))),
                              Text("\$${(precioItem * cantItem).toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Total abonado:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text("\$${(pedido['total'] ?? 0.0).toStringAsFixed(0)}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xff008f7a))),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  int _parseInt(String value) => int.tryParse(value) ?? 1;
}