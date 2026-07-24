import 'dart:ui';
import 'package:flutter/material.dart';
import '../shared/api_service.dart'; // Ajustá la ruta según tu proyecto
import 'admin_panel_page.dart';     // Importante para abrir el panel centralizado

class CatalogoPage extends StatefulWidget {
  const CatalogoPage({Key? key}) : super(key: key);

  @override
  State<CatalogoPage> createState() => _CatalogoPageState();
}

// 🎬 INYECTADO: TickerProviderStateMixin para el motor de fluidos dinámicos en el fondo
class _CatalogoPageState extends State<CatalogoPage> with TickerProviderStateMixin {
  List<dynamic> _productos = [];
  bool _cargando = false;
  final TextEditingController _searchController = TextEditingController();

  // 🎬 CONTROLADORES DE ANIMACIÓN
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _realizarBusqueda(""); // Carga inicial con el catálogo completo de activos

    // 🪐 CONFIGURACIÓN DEL GLOW VIVO (Efecto oscilación suave en el fondo oscuro)
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _glowController.dispose(); // 🚀 Limpieza obligatoria del Ticker
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _realizarBusqueda(String termino) async {
    setState(() => _cargando = true);
    final resultados = await ApiService.buscarProductos(termino);
    setState(() {
      _productos = resultados;
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF02040A), // 🌙 Base ultra oscura unificada para maximizar el contraste web
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Forrajería Antón - Catálogo',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        backgroundColor: Colors.white.withOpacity(0.01), // AppBar traslúcido unificado
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(color: Colors.transparent),
          ),
        ),
        shape: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05), width: 1)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.admin_panel_settings, color: Colors.white, size: 26),
            tooltip: "Panel de Control Interno",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AdminPanelPage()),
              ).then((_) {
                _realizarBusqueda(_searchController.text);
              });
            },
          ),
          const SizedBox(width: 14),
        ],
      ),
      body: Stack(
        children: [
          // 🪐 FIXED STACK: Positioned como hijo directo raíz - Foco Violeta superior izquierdo
          Positioned(
            top: -60,
            left: -60,
            child: ScaleTransition(
              scale: _glowAnimation,
              child: Container(
                width: 350,
                height: 350,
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

          // 🪐 FIXED STACK: Positioned como hijo directo raíz - Foco Azul Eléctrico inferior derecho
          Positioned(
            bottom: -40,
            right: -80,
            child: ScaleTransition(
              scale: _glowAnimation,
              child: Container(
                width: 440,
                height: 440,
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

          // CAPA DE CONTENIDO PRINCIPAL
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  const SizedBox(height: 4),
                  // BARRA DE BÚSQUEDA LIQUID GLASS
                  _buildTarjetaCrystal(
                    radio: 16,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) => _realizarBusqueda(value),
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                        decoration: InputDecoration(
                          hintText: 'Buscar alimento, accesorio, marca...',
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
                          prefixIcon: const Icon(Icons.search, color: Color(0xFF00D2FF), size: 22), // Detalle cian
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // RESULTADOS EN GRID DINÁMICO CRISTALIZADO
                  Expanded(
                    child: _cargando
                        ? const Center(child: CircularProgressIndicator(color: Color(0xFF2F80ED)))
                        : _productos.isEmpty
                        ? Center(child: Text('No se encontraron productos.', style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.4))))
                        : GridView.builder(
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 320,
                        childAspectRatio: 4 / 3,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: _productos.length,
                      itemBuilder: (context, index) {
                        final p = _productos[index];
                        return _buildTarjetaCrystal(
                          radio: 16,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Badge de la Familia traslúcido
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF00D2FF).withOpacity(0.04), // Fondo oscuro sutil unificado
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: const Color(0xFF00D2FF).withOpacity(0.2), width: 0.8),
                                      ),
                                      child: Text(
                                        p['familia'] ?? 'GENERAL',
                                        style: const TextStyle(color: Color(0xFF00D2FF), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.3),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      p['nombre'] ?? '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white, height: 1.3),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Cód: ${p['codigo']}',
                                      style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.35)),
                                    ),
                                  ],
                                ),
                                // PRECIO DESTACADO BLANCO/ZENTRA HIGH CONTRAST
                                Text(
                                  '\$${p['precio']}',
                                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🔥 EL FIX MAESTRO PARA EL CELULAR: Cambiado el color a la base oscura con opacidad calibrada
  Widget _buildTarjetaCrystal({required Widget child, double radio = 22}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12), // Desenfoque optimizado para navegadores móviles
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF040712).withOpacity(0.35), // Fuerza al motor gráfico web a transparentar de forma limpia
            borderRadius: BorderRadius.circular(radio),
            border: Border.all(color: Colors.white.withOpacity(0.05), width: 1.0),
          ),
          child: child,
        ),
      ),
    );
  }
}