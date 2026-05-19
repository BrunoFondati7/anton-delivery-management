import 'dart:ui';
import 'package:flutter/material.dart';
import '../../shared/api_service.dart';
import '../controllers/carrito_controller.dart';
import '../../shared/models/producto.dart';

class ProductosScreen extends StatefulWidget {
  final String familia;
  final String? terminoBusqueda; // Parámetro opcional para la barra del menú global

  const ProductosScreen({super.key, required this.familia, this.terminoBusqueda});

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen> {
  String? subcategoriaSeleccionada;

  // 📂 Mapeo exacto de los rubros que procesa tu importador masivo
  List<String> _obtenerSubcategorias() {
    if (widget.familia == 'ALIMENTO BALANCEADO') {
      return ["KGP", "KGG", "OFERTA PERRO", "OFERTA GATO"];
    } else if (widget.familia == 'VARIOS') {
      return ["PIEDRAS SANITARIAS", "SEMILLA", "ALMOHADON"];
    }
    return [];
  }

  // 🚀 LÓGICA DE CARGA INTELIGENTE RECONFIGURADA PARA KGP Y KGG
  Future<List<dynamic>> _cargarDataDelBackend() async {
    if (widget.familia == 'BUSQUEDA' && widget.terminoBusqueda != null) {
      return await ApiService.buscarProductos(widget.terminoBusqueda!);
    }

    // 🍖 Si entra por Alimentos, junta las bolsas grandes, los sueltos por kilo y las ofertas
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

    // 🪵 Si entra por la tarjeta de Varios, unifica sus sub-familias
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

  @override
  Widget build(BuildContext context) {
    final subcategorias = _obtenerSubcategorias();

    // Título dinámico y estético para el AppBar
    String tituloAppBar = widget.familia;
    if (widget.familia == 'ALIMENTO BALANCEADO') tituloAppBar = 'Alimentos';
    if (widget.familia == 'VARIOS') tituloAppBar = 'Hogar y Varios';
    if (widget.familia == 'BUSQUEDA') tituloAppBar = 'Resultados para: "${widget.terminoBusqueda}"';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
            tituloAppBar,
            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xff0d1b2a), letterSpacing: 0.5)
        ),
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
            colors: [Color(0xffbfe3f1), Color(0xfff8f9fa), Color(0xffa1c4fd)],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. BARRA DE CHIPS DESLIZABLES (Solo si la familia tiene sub-rubros)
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
                        child: FilterChip(
                          label: Text(
                              sub,
                              style: TextStyle(
                                color: esSeleccionada ? Colors.white : const Color(0xff0d1b2a),
                                fontWeight: esSeleccionada ? FontWeight.bold : FontWeight.normal,
                                fontSize: 13,
                              )
                          ),
                          selected: esSeleccionada,
                          selectedColor: const Color(0xff008f7a),
                          backgroundColor: Colors.white.withOpacity(0.3),
                          checkmarkColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          side: BorderSide(
                            color: esSeleccionada ? Colors.transparent : const Color(0xff0d1b2a).withOpacity(0.15),
                            width: 1.5,
                          ),
                          onSelected: (bool seleccionado) {
                            setState(() { subcategoriaSeleccionada = seleccionado ? sub : null; });
                          },
                        ),
                      );
                    },
                  ),
                ),

              // 2. GRILLA UNIFICADA ADAPTATIVA WEB / CELULAR
              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: _cargarDataDelBackend(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: Color(0xff008f7a)));
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(
                        child: Text(
                          'No se encontraron productos disponibles.',
                          style: TextStyle(color: Color(0xff0d1b2a), fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                      );
                    }

                    List<dynamic> productos = snapshot.data!;

                    // 🔍 FILTRADO ULTRA-FLEXIBLE CON REGEXP (CORREGIDO PARA ALIMENTOS)
                    if (subcategoriaSeleccionada != null) {
                      String query = subcategoriaSeleccionada!.toUpperCase().trim();

                      productos = productos.where((json) {
                        String nombreProd = (json['nombre'] ?? '').toString().toUpperCase().trim();
                        String familiaProd = (json['familia'] ?? '').toString().toUpperCase().trim();

                        // Caso A: Macheo directo por familia (Piedras, Semilla, Almohadon)
                        if (familiaProd == query) return true;

                        // Caso B: Si el chip tiene espacios (ej: "OFERTA PERRO") o el nombre del DBF tiene espacios múltiples
                        // Usamos \s+ para dividir por cualquier cantidad de espacios en blanco invisibles
                        List<String> palabrasFiltro = query.split(RegExp(r'\s+'));

                        // Validamos que CADA palabra del chip esté dentro del nombre del producto
                        return palabrasFiltro.every((palabra) {
                          return nombreProd.contains(palabra.trim());
                        });
                      }).toList();
                    }

                    if (productos.isEmpty) {
                      return const Center(
                        child: Text(
                          'No hay productos para este filtro.',
                          style: TextStyle(color: Color(0xff0d1b2a), fontSize: 15, fontWeight: FontWeight.w500),
                        ),
                      );
                    }

                    // 🖥️ DISEÑO ADAPTATIVO: Clava 4 columnas en web de PC para que no queden gigantes
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        int columnas = constraints.maxWidth > 900 ? 4 : (constraints.maxWidth > 600 ? 3 : 2);
                        double aspect = constraints.maxWidth > 900 ? 0.85 : 0.75;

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
      ),
    );
  }

  Widget _buildTarjetaProductoCrystal(BuildContext context, Map<String, dynamic> json) {
    String codigo = json['codigo'] ?? '';
    String nombre = json['nombre'] ?? 'Producto sin nombre';
    double precio = (json['precio'] ?? 0.0).toDouble();

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.25),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xff0d1b2a).withOpacity(0.15), width: 1.8),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Icon(Icons.shopping_bag_outlined, size: 38, color: Color(0xff061a37)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                nombre,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xff0d1b2a)),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '\$${precio.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xff008f7a)),
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: Color(0xff061a37),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.add, color: Colors.white, size: 16),
                      onPressed: () {
                        final prodModel = Producto(
                          codigo: codigo,
                          nombre: nombre,
                          precio: precio,
                          familia: widget.familia,
                        );
                        CarritoController().agregarProducto(prodModel);

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('$nombre agregado al carrito'),
                            duration: const Duration(seconds: 1),
                            backgroundColor: const Color(0xff061a37),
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
      ),
    );
  }
}