import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../shared/api_service.dart';
import '../../shared/models/producto.dart';
import '../controllers/carrito_controller.dart';

class PedidosScreen extends StatefulWidget {
  const PedidosScreen({super.key});

  @override
  State<PedidosScreen> createState() => _PedidosScreenState();
}

class _PedidosScreenState extends State<PedidosScreen> with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _filtroBusqueda = "";
  List<dynamic> _pedidosCompletos = [];
  late Future<dynamic> _futurePedidos;

  // 🎬 CONTROLADORES DE ANIMACIÓN
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  // 🚀 ESTADO DE PROCESAMIENTO
  String? _pedidoProcesandoId;

  @override
  void initState() {
    super.initState();
    _futurePedidos = ApiService.obtenerHistorialPedidos();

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
    _glowController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refrescarHistorial() async {
    setState(() {
      _futurePedidos = ApiService.obtenerHistorialPedidos();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF02040A),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // GLOW 1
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

          // GLOW 2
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. CABECERA
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  child: Row(
                    children: [
                      _buildTarjetaCrystal(
                        radio: 25,
                        child: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(25),
                            child: Image.asset(
                              'assets/logo_anton.png',
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Icon(Icons.pets, color: Colors.white.withOpacity(0.4)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        "Mis Compras",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. BARRA DE BÚSQUEDA
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                  child: _buildTarjetaCrystal(
                    radio: 18,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          setState(() {
                            _filtroBusqueda = value.toLowerCase().trim();
                          });
                        },
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                        decoration: InputDecoration(
                          hintText: "Buscar por dirección o fecha...",
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
                          prefixIcon: Icon(Icons.search, color: Colors.white.withOpacity(0.5)),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // 3. LISTADO
                Expanded(
                  child: RefreshIndicator(
                    color: const Color(0xFF2F80ED),
                    onRefresh: _refrescarHistorial,
                    child: FutureBuilder<dynamic>(
                      future: _futurePedidos,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(color: Color(0xFF2F80ED)),
                          );
                        }

                        final List<dynamic> datosHistorial =
                        (snapshot.data is List) ? (snapshot.data as List<dynamic>) : <dynamic>[];

                        if (datosHistorial.isEmpty) {
                          return _buildEstadoVacio();
                        }

                        _pedidosCompletos = datosHistorial;

                        List<dynamic> pedidosFiltrados = _pedidosCompletos.where((pedido) {
                          String direccion = (pedido['direccion'] ?? '').toString().toLowerCase();
                          String fecha = (pedido['fechaCreacion'] ?? '').toString().toLowerCase();
                          return direccion.contains(_filtroBusqueda) || fecha.contains(_filtroBusqueda);
                        }).toList();

                        if (pedidosFiltrados.isEmpty) {
                          return ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 100),
                              Center(
                                child: Text(
                                  "No se encontraron coincidencias.",
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.4),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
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
        ],
      ),
    );
  }

  Widget _buildTarjetaCrystal({required Widget child, double radio = 22}) {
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

  Widget _buildTarjetaPedidoSimpleCrystal(Map<String, dynamic> pedido) {
    String direccion = pedido['direccion'] ?? 'Retiro por Local';
    double total = (pedido['total'] ?? 0.0).toDouble();
    String idPedido = (pedido['id'] ?? pedido['idPedido'] ?? pedido['fechaCreacion']).toString();

    bool estaCargando = _pedidoProcesandoId == idPedido;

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
      cantProductos = (pedido['items'] as List)
          .fold(0, (sum, item) => sum + _parseInt(item['cantidad'].toString()));
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: _buildTarjetaCrystal(
        child: Padding(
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
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    fechaFormateada,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.4),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "$cantProductos ${cantProductos == 1 ? 'producto' : 'productos'}",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.45),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '\$${total.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                child: Divider(color: Colors.white.withOpacity(0.05), height: 1),
              ),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.white.withOpacity(0.2), width: 1.2),
                          backgroundColor: Colors.white.withOpacity(0.02),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => _mostrarDetallePedidoModal(context, pedido),
                        child: Text(
                          "Ver detalle",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.65),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2F80ED),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                          shadowColor: const Color(0xFF2F80ED).withOpacity(0.25),
                        ),
                        onPressed: estaCargando
                            ? null
                            : () => _clonarPedidoAlCarritoInteligente(pedido, idPedido),
                        child: estaCargando
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2),
                        )
                            : const Text(
                          "Repetir compra",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEstadoVacio() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 150),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.assignment_outlined, size: 48, color: Colors.white.withOpacity(0.2)),
              const SizedBox(height: 16),
              Text(
                "Aún no tienes compras registradas",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withOpacity(0.4),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 🚀 MÉTODO ULTRA OPTIMIZADO PARA REPETIR COMPRA
  void _clonarPedidoAlCarritoInteligente(Map<String, dynamic> pedido, String idPedido) async {
    if (pedido['items'] == null) return;

    setState(() {
      _pedidoProcesandoId = idPedido;
    });

    List<dynamic> itemsHistoricos = pedido['items'];
    final carrito = CarritoController();

    try {
      // 🚀 Consulta optimizada en segundo plano
      List<dynamic> catalogoVigenteJson = await ApiService.buscarProductos("");

      for (var itemHist in itemsHistoricos) {
        String codigoHist =
        (itemHist['producto_codigo'] ?? itemHist['codigo'] ?? '').toString().trim();
        int cantidadHist = _parseInt(itemHist['cantidad'].toString());

        var productoActualJson = catalogoVigenteJson.firstWhere(
              (p) => (p['codigo'] ?? '').toString().trim() == codigoHist,
          orElse: () => null,
        );

        String nombre = productoActualJson != null
            ? (productoActualJson['nombre'] ?? 'Producto')
            : (itemHist['producto_nombre'] ?? 'Producto');
        double precio = productoActualJson != null
            ? (productoActualJson['precio'] ?? 0.0).toDouble()
            : (itemHist['precio_unitario'] ?? 0.0).toDouble();
        String familia = productoActualJson != null
            ? (productoActualJson['familia'] ?? 'VARIOS')
            : 'VARIOS';

        Producto productoActualizado = Producto(
          codigo: codigoHist,
          nombre: nombre,
          precio: precio,
          familia: familia,
        );

        for (int i = 0; i < cantidadHist; i++) {
          carrito.agregarProducto(productoActualizado);
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Productos agregados al carrito con éxito! 🛒'),
          backgroundColor: Color(0xFF00D2FF),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint("Error al sincronizar precios: $e");
    } finally {
      if (mounted) {
        setState(() {
          _pedidoProcesandoId = null;
        });
      }
    }
  }

  void _mostrarDetallePedidoModal(BuildContext context, Map<String, dynamic> pedido) {
    List<dynamic> items = pedido['items'] ?? [];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ClipRRect(
          borderRadius:
          const BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF040712).withOpacity(0.92),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
                border: Border.all(
                  color: Colors.white.withOpacity(0.05),
                  width: 1.1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Detalle de la compra",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (context, idx) {
                        final item = items[idx];
                        double precioItem =
                        (item['precio_unitario'] ?? item['precio'] ?? 0.0).toDouble();
                        int cantItem = _parseInt(item['cantidad'].toString());
                        String nombreItem = item['producto_nombre'] ?? item['nombre'] ?? 'Producto';

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  "${cantItem}x $nombreItem",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white70,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                "\$${(precioItem * cantItem).toStringAsFixed(0)}",
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20.0),
                    child: Divider(color: Colors.white.withOpacity(0.05), height: 1),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Total abonado:",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.65),
                        ),
                      ),
                      Text(
                        "\$${(pedido['total'] ?? 0.0).toStringAsFixed(0)}",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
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