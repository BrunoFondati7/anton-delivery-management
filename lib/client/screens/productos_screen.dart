import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/api_service.dart';
import '../controllers/carrito_controller.dart';
import '../../shared/models/producto.dart';
import 'carrito_screen.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ProductosScreen extends StatefulWidget {
  final String familia;
  final String? terminoBusqueda; // Parámetro de la barra del menú global

  const ProductosScreen({super.key, required this.familia, this.terminoBusqueda});

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen> with TickerProviderStateMixin {
  String? subcategoriaSeleccionada;
  final _carrito = CarritoController();
  String _codigoPostalUsuario = "";

  // 🎬 CONTROLADORES DE ANIMACIÓN
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _chequearZonaUsuario();

    // 🪐 CONFIGURACIÓN DEL GLOW VIVO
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
    super.dispose();
  }

  void _chequearZonaUsuario() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _codigoPostalUsuario = prefs.getString('user_cp') ?? '';
      });
    } catch (e) {
      print("Error al verificar código postal en catálogo: $e");
    }
  }

  List<String> _obtenerSubcategorias() {
    if (widget.familia == 'ALIMENTO BALANCEADO') {
      return ["KGP", "KGG", "OFERTA PERRO", "OFERTA GATO"];
    } else if (widget.familia == 'VARIOS') {
      return ["PIEDRAS SANITARIAS", "SEMILLA", "ALMOHADON"];
    }
    return [];
  }

  Future<List<dynamic>> _cargarDataDelBackend() async {
    if (widget.familia == 'BUSQUEDA' && widget.terminoBusqueda != null && widget.terminoBusqueda!.trim().isNotEmpty) {
      return await ApiService.buscarProductos(widget.terminoBusqueda!.trim());
    }

    if (widget.familia == 'ALIMENTO BALANCEADO') {
      final resultados = await Future.wait([
        ApiService.obtenerProductosPorFamilia('ALIMENTO BALANCEADO'),
        ApiService.obtenerProductosPorFamilia('KGP'),
        ApiService.obtenerProductosPorFamilia('KGG'),
        ApiService.obtenerProductosPorFamilia('OFERTA PERRO'),
        ApiService.obtenerProductosPorFamilia('OFERTA GATO'),
      ]);
      return resultados.expand((lista) => lista).toList();
    }

    if (widget.familia == 'VARIOS') {
      final resultados = await Future.wait([
        ApiService.obtenerProductosPorFamilia('VARIOS'),
        ApiService.obtenerProductosPorFamilia('SEMILLA'),
        ApiService.obtenerProductosPorFamilia('ALMOHADON'),
        ApiService.obtenerProductosPorFamilia('PIEDRAS SANITARIAS'),
      ]);
      return resultados.expand((lista) => lista).toList();
    }

    return await ApiService.obtenerProductosPorFamilia(widget.familia);
  }

  // 🔍 WIDGET AUXILIAR PARA RENDERIZAR LA CABECERA DEL APPBAR
  Widget _buildTituloAppBar() {
    if (widget.familia == 'BUSQUEDA' && widget.terminoBusqueda != null && widget.terminoBusqueda!.trim().isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'RESULTADOS DE BÚSQUEDA',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Color(0xFF00D2FF),
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            '"${widget.terminoBusqueda!.toUpperCase().trim()}"',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    }

    String titulo = widget.familia;
    if (widget.familia == 'ALIMENTO BALANCEADO') titulo = 'Alimentos';
    if (widget.familia == 'VARIOS') titulo = 'Hogar y Varios';

    return Text(
      titulo,
      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subcategorias = _obtenerSubcategorias();

    return Scaffold(
      backgroundColor: const Color(0xFF02040A),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: _buildTituloAppBar(), // 👈 Titulo dinámico personalizado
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
          // GLOW 1: Cian Neón
          Positioned(
            top: -40,
            left: -40,
            child: ScaleTransition(
              scale: _glowAnimation,
              child: Container(
                width: 350,
                height: 350,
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

          // GLOW 2: Azul Eléctrico
          Positioned(
            bottom: -60,
            right: -60,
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

          // CAPA DE CONTENIDO FLOTANTE
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ALERTA LOGÍSTICA PARA ZONAS ESPECÍFICAS
                if (_codigoPostalUsuario == "1641" || _codigoPostalUsuario == "1640")
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                    child: _buildTarjetaCrystal(
                      radio: 16,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.02),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFFA726).withOpacity(0.2), width: 1.2),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, color: Color(0xFFFFB300), size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                "Zona Acassuso / Martínez: Los pedidos se entregan exclusivamente en el reparto de la tarde.",
                                style: TextStyle(
                                  color: const Color(0xFFFFA726),
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.2,
                                  shadows: [
                                    Shadow(
                                      color: const Color(0xFFFFA726).withOpacity(0.3),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // BARRA DE CHIPS DESLIZABLES
                if (subcategorias.isNotEmpty && widget.familia != 'BUSQUEDA')
                  SizedBox(
                    height: 60,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10.0),
                      itemCount: subcategorias.length,
                      itemBuilder: (context, index) {
                        final sub = subcategorias[index];
                        final esSeleccionada = subcategoriaSeleccionada == sub;
                        return Padding(
                          padding: const EdgeInsets.only(right: 10.0),
                          child: Theme(
                            data: Theme.of(context).copyWith(canvasColor: Colors.transparent),
                            child: FilterChip(
                              label: Text(
                                  sub,
                                  style: TextStyle(
                                    color: esSeleccionada ? const Color(0xFF00D2FF) : Colors.white.withOpacity(0.55),
                                    fontWeight: esSeleccionada ? FontWeight.w900 : FontWeight.w600,
                                    fontSize: 13,
                                    letterSpacing: 0.5,
                                    shadows: esSeleccionada ? [
                                      Shadow(
                                        color: const Color(0xFF00D2FF).withOpacity(0.4),
                                        blurRadius: 6,
                                      )
                                    ] : null,
                                  )
                              ),
                              selected: esSeleccionada,
                              selectedColor: const Color(0xFF2F80ED).withOpacity(0.15),
                              backgroundColor: const Color(0xFF040712).withOpacity(0.2),
                              surfaceTintColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              elevation: 0,
                              pressElevation: 0,
                              checkmarkColor: const Color(0xFF00D2FF),
                              showCheckmark: true,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              side: BorderSide(
                                color: esSeleccionada ? const Color(0xFF00D2FF).withOpacity(0.5) : Colors.white.withOpacity(0.06),
                                width: 1.2,
                              ),
                              onSelected: (bool seleccionado) {
                                setState(() { subcategoriaSeleccionada = seleccionado ? sub : null; });
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                // GRILLA UNIFICADA ADAPTATIVA
                Expanded(
                  child: FutureBuilder<List<dynamic>>(
                    future: _cargarDataDelBackend(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: Color(0xFF2F80ED)));
                      }

                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return Center(
                          child: Text(
                            widget.familia == 'BUSQUEDA'
                                ? 'No encontramos coincidencias para "${widget.terminoBusqueda}"'
                                : 'No se encontraron productos disponibles.',
                            style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 15, fontWeight: FontWeight.w500),
                            textAlign: TextAlign.center,
                          ),
                        );
                      }

                      List<dynamic> productos = snapshot.data!;

                      // FILTRADO CON REGEXP SI SE SELECCIONÓ UN CHIP DE SUBCATEGORÍA
                      if (subcategoriaSeleccionada != null) {
                        String query = subcategoriaSeleccionada!.toUpperCase().trim();

                        productos = productos.where((json) {
                          String nombreProd = (json['nombre'] ?? '').toString().toUpperCase().trim();
                          String familiaProd = (json['familia'] ?? '').toString().toUpperCase().trim();

                          if (familiaProd == query) return true;

                          List<String> palabrasFiltro = query.split(RegExp(r'\s+'));

                          return palabrasFiltro.every((palabra) {
                            return nombreProd.contains(palabra.trim());
                          });
                        }).toList();
                      }

                      if (productos.isEmpty) {
                        return Center(
                          child: Text(
                            'No hay productos para este filtro.',
                            style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 15, fontWeight: FontWeight.w500),
                          ),
                        );
                      }

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          int columnas = constraints.maxWidth > 900 ? 4 : (constraints.maxWidth > 600 ? 3 : 2);
                          double aspect = constraints.maxWidth > 900 ? 0.85 : 0.72;

                          return GridView.builder(
                            padding: const EdgeInsets.all(24.0),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columnas,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                              childAspectRatio: aspect,
                            ),
                            itemCount: productos.length,
                            itemBuilder: (context, index) {
                              return _buildTarjetaProductoCrystal(context, productos[index]);
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

      // BOTÓN FLOTANTE DEL CARRITO
      floatingActionButton: ValueListenableBuilder(
        valueListenable: _carrito.items,
        builder: (context, items, child) {
          int totalArticulosCarrito = 0;
          for (var item in items) {
            totalArticulosCarrito += item.cantidad;
          }

          if (totalArticulosCarrito == 0) return const SizedBox.shrink();

          return FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CarritoScreen()),
              ).then((_) {
                setState(() {});
              });
            },
            backgroundColor: const Color(0xFF2F80ED),
            foregroundColor: Colors.white,
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            icon: const Icon(Icons.shopping_basket_outlined),
            label: Text('Ver mi carrito ($totalArticulosCarrito)', style: const TextStyle(fontWeight: FontWeight.bold)),
          );
        },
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

  Widget _buildTarjetaProductoCrystal(BuildContext context, Map<String, dynamic> json) {
    String codigo = (json['codigo'] ?? '').toString().trim();
    String nombre = json['nombre'] ?? 'Producto sin nombre';
    double precio = (json['precio'] ?? 0.0).toDouble();

    Future<String?> obtenerTextoBase64(String cod) async {
      try {
        final url = Uri.parse('https://forrajeria-anton-backend.onrender.com/api/productos/$cod/foto');
        final response = await http.get(url);
        if (response.statusCode == 200 && response.body.isNotEmpty) {
          String textoLimpio = response.body.replaceAll('"', '').trim();
          return textoLimpio;
        }
      } catch (e) {
        print("Error en streaming de foto individual: $e");
      }
      return null;
    }

    return _buildTarjetaCrystal(
      radio: 22,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.02),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.04)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: FutureBuilder<String?>(
                    future: obtenerTextoBase64(codigo),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF00D2FF)),
                          ),
                        );
                      }

                      if (snapshot.hasData && snapshot.data != null) {
                        try {
                          return Image.memory(
                            base64Decode(snapshot.data!),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Icon(Icons.broken_image_rounded, size: 30, color: Colors.white.withOpacity(0.3)),
                          );
                        } catch (e) {
                          return Icon(Icons.broken_image_rounded, size: 30, color: Colors.white.withOpacity(0.3));
                        }
                      }
                      return Icon(Icons.pets_rounded, size: 30, color: Colors.white.withOpacity(0.3));
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              nombre,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFE2E8F0),
                  height: 1.3
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '\$${precio.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.3),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2F80ED),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.add, color: Colors.white, size: 18),
                    onPressed: () {
                      final prodModel = Producto(
                        codigo: codigo,
                        nombre: nombre,
                        precio: precio,
                        familia: widget.familia,
                      );
                      _carrito.agregarProducto(prodModel);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('$nombre agregado al carrito'),
                          duration: const Duration(seconds: 1),
                          backgroundColor: const Color(0xFF2F80ED),
                        ),
                      );
                    },
                  ),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}