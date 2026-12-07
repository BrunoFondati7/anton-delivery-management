import 'dart:convert';
import 'dart:ui';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:forrajeria_anton_envios/client/screens/productos_screen.dart';
import 'package:forrajeria_anton_envios/client/screens/carrito_screen.dart';
import 'package:forrajeria_anton_envios/client/screens/pedidos_screen.dart';
import 'package:forrajeria_anton_envios/client/screens/mi_perfil_screen.dart';
import '../controllers/carrito_controller.dart';
import '../../shared/utils/calculador_repartos.dart';

class MenuPrincipalScreen extends StatefulWidget {
  const MenuPrincipalScreen({super.key});

  @override
  State<MenuPrincipalScreen> createState() => _MenuPrincipalScreenState();
}

class _MenuPrincipalScreenState extends State<MenuPrincipalScreen> with TickerProviderStateMixin {
  int _indiceActual = 0;
  final _carrito = CarritoController();

  // VARIABLES DE PERSISTENCIA LOCAL
  String _nombrePersistido = "Cliente";
  String _direccionPersistida = "Dirección no especificada";
  String _urlFotoNet = "";
  Uint8List? _avatarBytes; // 🚀 Bytes puros decodificados en memoria

  // BÚSQUEDA EN TIEMPO REAL
  final TextEditingController _searchController = TextEditingController();

  // Motor de Lava Infinita 3.0
  late AnimationController _lavaController;

  // Entrada fluida de la interfaz
  late AnimationController _fadeController;
  late Animation<double> _interfazFadeAnimation;
  late Animation<double> _interfazScaleAnimation;

  // Control del Hover del mouse en las categorías
  int _categoriaHoveredIndex = -1;

  bool _manejarAtajoTecladoAdmin(KeyEvent event) {
    if (event is! KeyDownEvent) return false;

    final bool esCtrlShiftA =
        HardwareKeyboard.instance.isControlPressed &&
            HardwareKeyboard.instance.isShiftPressed &&
            event.logicalKey == LogicalKeyboardKey.keyA;

    final bool esF9 = event.logicalKey == LogicalKeyboardKey.f9;

    if ((esCtrlShiftA || esF9) && mounted) {
      Navigator.pushNamed(context, '/auth');
      return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_manejarAtajoTecladoAdmin);
    _recuperarDatosSesion();

    _lavaController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    )..repeat();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _interfazFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );

    _interfazScaleAnimation = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOutCubic),
    );

    _fadeController.forward();
  }

  // 📂 LÓGICA DE RECUPERACIÓN SINCRO CON TUS CLAVES REALES DE LOCALSTORAGE
  Future<void> _recuperarDatosSesion() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Coincidencia exacta con tu LocalStorage: 'user_photo' o 'perfil_foto'
    String foto = prefs.getString('user_photo') ??
        prefs.getString('perfil_foto') ??
        prefs.getString('foto') ?? '';

    // 2. Coincidencia exacta con tu LocalStorage: 'user_name' y 'user_address'
    String nombre = prefs.getString('user_name') ?? prefs.getString('perfil_nombre') ?? 'Cliente';
    String direccion = prefs.getString('user_address') ?? prefs.getString('perfil_direccion') ?? 'Dirección no especificada';

    Uint8List? bytesProcesados;
    String urlProcesada = "";

    if (foto.isNotEmpty) {
      // 🚀 LIMPIEZA DE FORMATO: Quita comillas externas del LocalStorage Web
      foto = foto.replaceAll('"', '').trim();

      if (foto.startsWith('http://') || foto.startsWith('https://')) {
        urlProcesada = foto;
      } else {
        try {
          // Si trae prefijo data:image/...;base64,
          if (foto.contains(',')) {
            foto = foto.split(',').last;
          }
          // Sanitizamos caracteres de escape o espacios
          foto = foto.replaceAll('\n', '').replaceAll('\r', '').replaceAll(' ', '').trim();

          // Decodificación directa limpia
          bytesProcesados = base64Decode(foto);
        } catch (e) {
          debugPrint("⚠️ Error decodificando foto de perfil Base64: $e");
        }
      }
    }

    if (mounted) {
      setState(() {
        _nombrePersistido = nombre;
        _direccionPersistida = direccion;
        _avatarBytes = bytesProcesados;
        _urlFotoNet = urlProcesada;
      });
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_manejarAtajoTecladoAdmin);
    _lavaController.dispose();
    _fadeController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  TextStyle _techTextStyle({
    required double fontSize,
    required FontWeight fontWeight,
    Color color = Colors.white,
    double letterSpacing = 0.0,
    List<Shadow>? shadows,
  }) {
    return TextStyle(
      fontFamily: 'Orbitron',
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      shadows: shadows,
    );
  }

  void _ejecutarBusqueda(String valor) {
    String termino = valor.trim();
    if (termino.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProductosScreen(familia: 'BUSQUEDA', terminoBusqueda: termino),
      ),
    ).then((_) => _recuperarDatosSesion());
  }

  // 🖼️ RENDERIZADOR DEL AVATAR CON RETORNO A ÍCONO
  Widget _buildAvatarHeader() {
    if (_avatarBytes != null && _avatarBytes!.isNotEmpty) {
      return ClipOval(
        child: Image.memory(
          _avatarBytes!,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
          const Icon(Icons.person, color: Color(0xFF00F5D4), size: 28),
        ),
      );
    } else if (_urlFotoNet.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          _urlFotoNet,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
          const Icon(Icons.person, color: Color(0xFF00F5D4), size: 28),
        ),
      );
    }

    return const Icon(Icons.person, color: Color(0xFF00F5D4), size: 28);
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? datosUsuario =
    ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    final double alturaTeclado = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFF02040A),
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _lavaController,
            builder: (context, child) {
              return CustomPaint(
                size: Size(MediaQuery.of(context).size.width, MediaQuery.of(context).size.height),
                painter: AdvancedLavaTexturePainter(
                  progress: _lavaController.value,
                  tecladoAbierto: alturaTeclado > 0,
                ),
              );
            },
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(color: Colors.transparent),
            ),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _interfazFadeAnimation,
              child: ScaleTransition(
                scale: _interfazScaleAnimation,
                child: IndexedStack(
                  index: _indiceActual,
                  children: [
                    _buildHomeExtrovertida(context, datosUsuario),
                    _indiceActual == 1 ? const PedidosScreen() : const SizedBox.shrink(),
                    _indiceActual == 2 ? const MiPerfilScreen() : const SizedBox.shrink(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _indiceActual == 0
          ? ValueListenableBuilder(
        valueListenable: _carrito.items,
        builder: (context, items, child) {
          int totalArticulosCarrito = 0;
          for (var item in items) {
            totalArticulosCarrito += item.cantidad;
          }
          if (totalArticulosCarrito == 0) return const SizedBox.shrink();

          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF9D4EDD).withOpacity(0.4),
                  blurRadius: 25,
                ),
              ],
            ),
            child: FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CarritoScreen()),
                ).then((_) {
                  _recuperarDatosSesion();
                  setState(() {});
                });
              },
              backgroundColor: const Color(0xFF7B2CBF),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: Colors.white.withOpacity(0.2), width: 1),
              ),
              icon: const Icon(Icons.shopping_basket_outlined, color: Colors.white),
              label: Text(
                'VER CARRITO ($totalArticulosCarrito)',
                style: _techTextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.0),
              ),
            ),
          );
        },
      )
          : null,
      bottomNavigationBar: FadeTransition(
        opacity: _interfazFadeAnimation,
        child: _buildBottomNavigationBarPremium(),
      ),
    );
  }

  Widget _buildHomeExtrovertida(BuildContext context, Map<String, dynamic>? datosUsuario) {
    String nombreCompleto = datosUsuario?['Nombre'] ?? datosUsuario?['nombre'] ?? _nombrePersistido;
    String direccionUsuario = datosUsuario?['Direccion'] ?? datosUsuario?['direccion'] ?? _direccionPersistida;

    String primerNombre = nombreCompleto.trim().split(' ').first;
    if (primerNombre.isNotEmpty) {
      primerNombre = primerNombre[0].toUpperCase() + primerNombre.substring(1).toLowerCase();
    }

    final String saludo = (primerNombre.isEmpty || primerNombre.toLowerCase() == 'cliente')
        ? '¡HOLA!'
        : 'HOLA, $primerNombre';

    final String textoDireccion = (direccionUsuario.trim().isEmpty ||
        direccionUsuario.toLowerCase().contains('no especificada') ||
        direccionUsuario.toLowerCase().contains('cargando'))
        ? 'CARGÁ TU ENVÍO AL FINALIZAR EL CARRITO'
        : direccionUsuario.toUpperCase();

    final proximoReparto = CalculadorRepartos.obtenerProximoReparto();

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.0),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFF9D4EDD), Color(0xFF00F5D4)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF0B0F19),
                        ),
                        child: _buildAvatarHeader(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            saludo,
                            style: _techTextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                              shadows: [
                                Shadow(color: const Color(0xFF00F5D4).withOpacity(0.3), blurRadius: 10),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, color: Color(0xFF00F5D4), size: 14),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  textoDireccion,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white.withOpacity(0.5),
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _buildBotonAccionHeader(Icons.shopping_cart_outlined, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CarritoScreen()),
                      ).then((_) {
                        _recuperarDatosSesion();
                        setState(() {});
                      });
                    }),
                  ],
                ),
                const SizedBox(height: 32),

                // 🔍 BARRA DE BÚSQUEDA
                _buildTarjetaGlassmorphic(
                  isHovered: false,
                  radio: 20,
                  child: Container(
                    height: 58,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, color: Color(0xFF00F5D4), size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            style: _techTextStyle(fontSize: 15, fontWeight: FontWeight.w500, letterSpacing: 0.5),
                            textInputAction: TextInputAction.search,
                            onChanged: (_) => setState(() {}),
                            onSubmitted: _ejecutarBusqueda,
                            decoration: InputDecoration(
                              hintText: 'BUSCAR ALIMENTO, MARCAS...',
                              hintStyle: TextStyle(
                                color: Colors.white.withOpacity(0.25),
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        if (_searchController.text.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.close_rounded, color: Colors.white54, size: 20),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                _buildTarjetaGlassmorphic(
                  isHovered: false,
                  radio: 22,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF9D4EDD).withOpacity(0.08),
                          const Color(0xFF00F5D4).withOpacity(0.01),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    padding: const EdgeInsets.all(20.0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00F5D4).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.flash_on_rounded, color: Color(0xFF00F5D4), size: 26),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PRÓXIMO REPARTO PROGRAMADO',
                                style: _techTextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF9D4EDD),
                                  letterSpacing: 1.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${proximoReparto.diaEntrega} • ${proximoReparto.franjaHoraria}'.toUpperCase(),
                                style: _techTextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 38),

                Text(
                  'EXPLORAR RUBROS',
                  style: _techTextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Colors.white70),
                ),
                const SizedBox(height: 18),

                _buildTarjetaCategoriaPremium(
                  context: context,
                  index: 0,
                  titulo: 'ALIMENTOS PREMIUM',
                  familiaBD: 'ALIMENTO BALANCEADO',
                  tag: 'NUTRICIÓN',
                  icono: '🍖',
                  gradiente: [const Color(0xFF7B2CBF).withOpacity(0.30), const Color(0xFF03050D).withOpacity(0.05)],
                  alto: 150,
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _buildTarjetaCategoriaPremium(
                        context: context,
                        index: 1,
                        titulo: 'HOGAR / VARIOS',
                        familiaBD: 'VARIOS',
                        tag: 'EQUIPAMIENTO',
                        icono: '🪵',
                        gradiente: [const Color(0xFF24243e).withOpacity(0.30), const Color(0xFF03050D).withOpacity(0.05)],
                        alto: 160,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTarjetaCategoriaPremium(
                        context: context,
                        index: 2,
                        titulo: 'ART. LIMPIEZA',
                        familiaBD: 'ART. LIMPIEZA',
                        tag: 'HIGIENE',
                        icono: '🧹',
                        gradiente: [const Color(0xFF0f2027).withOpacity(0.30), const Color(0xFF03050D).withOpacity(0.05)],
                        alto: 160,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTarjetaGlassmorphic({required Widget child, required bool isHovered, double radio = 24}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      transform: isHovered ? (Matrix4.identity()..translate(0, -6, 0)) : Matrix4.identity(),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radio),
        boxShadow: isHovered
            ? [
          BoxShadow(
            color: const Color(0xFF00F5D4).withOpacity(0.12),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ]
            : [],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radio),
        child: Container(
          decoration: BoxDecoration(
            color: isHovered ? const Color(0xFF0E1424).withOpacity(0.65) : const Color(0xFF090D1A).withOpacity(0.55),
            borderRadius: BorderRadius.circular(radio),
            border: Border.all(
              color: isHovered ? const Color(0xFF00F5D4).withOpacity(0.4) : Colors.white.withOpacity(0.07),
              width: 1.2,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildBotonAccionHeader(IconData icono, VoidCallback accion) {
    return _buildTarjetaGlassmorphic(
      isHovered: false,
      radio: 14,
      child: InkWell(
        onTap: accion,
        child: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          child: Icon(icono, color: Colors.white, size: 22),
        ),
      ),
    );
  }

  Widget _buildTarjetaCategoriaPremium({
    required BuildContext context,
    required int index,
    required String titulo,
    required String familiaBD,
    required String tag,
    required String icono,
    required List<Color> gradiente,
    required double alto,
  }) {
    final bool estaHovered = _categoriaHoveredIndex == index;

    return MouseRegion(
      onEnter: (_) => setState(() => _categoriaHoveredIndex = index),
      onExit: (_) => setState(() => _categoriaHoveredIndex = -1),
      child: _buildTarjetaGlassmorphic(
        isHovered: estaHovered,
        radio: 24,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            splashColor: const Color(0xFF00F5D4).withOpacity(0.18),
            highlightColor: const Color(0xFF9D4EDD).withOpacity(0.1),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => ProductosScreen(familia: familiaBD)));
            },
            child: Container(
              height: alto,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: gradiente, begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(icono, style: const TextStyle(fontSize: 32)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white.withOpacity(0.1), width: 0.8),
                        ),
                        child: Text(
                          tag,
                          style: _techTextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white60, letterSpacing: 0.5),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: _techTextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 0.2)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            'VER CATÁLOGO',
                            style: TextStyle(color: const Color(0xFF00F5D4).withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_forward_rounded, size: 12, color: const Color(0xFF00F5D4).withOpacity(0.8)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBarPremium() {
    return Container(
      padding: const EdgeInsets.only(bottom: 20, left: 24, right: 24, top: 4),
      color: Colors.transparent,
      child: _buildTarjetaGlassmorphic(
        isHovered: false,
        radio: 24,
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItemPremium(Icons.grid_view_rounded, 'INICIO', _indiceActual == 0, () {
                setState(() => _indiceActual = 0);
                _recuperarDatosSesion(); // 🚀 Refresca los datos al volver a la solapa Inicio
              }),
              _buildNavItemPremium(Icons.receipt_long_rounded, 'PEDIDOS', _indiceActual == 1, () => setState(() => _indiceActual = 1)),
              _buildNavItemPremium(Icons.token_rounded, 'PERFIL', _indiceActual == 2, () => setState(() => _indiceActual = 2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItemPremium(IconData icono, String etiqueta, bool activo, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.fastOutSlowIn,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: activo ? const Color(0xFF9D4EDD).withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: activo ? Border.all(color: const Color(0xFF9D4EDD).withOpacity(0.25), width: 1.2) : null,
        ),
        child: Row(
          children: [
            Icon(icono, color: activo ? const Color(0xFF00F5D4) : Colors.white.withOpacity(0.35), size: 22),
            if (activo) ...[
              const SizedBox(width: 8),
              Text(etiqueta, style: _techTextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
            ],
          ],
        ),
      ),
    );
  }
}

// ===================================================================================
// 🪐 ENGINE ADVANCED 3.1: Ultra-Fast Render Engine
// ===================================================================================
class AdvancedLavaTexturePainter extends CustomPainter {
  final double progress;
  final bool tecladoAbierto;

  AdvancedLavaTexturePainter({required this.progress, required this.tecladoAbierto});

  @override
  void paint(Canvas canvas, Size size) {
    final double baseAngle = progress * 2 * math.pi;

    final double baseCentroY1 = tecladoAbierto ? size.height * 0.12 : size.height * 0.26;
    final double baseCentroY2 = tecladoAbierto ? size.height * 0.48 : size.height * 0.74;

    // Masa 1: Violeta XL
    final double x1 = size.width * 0.35 + math.sin(baseAngle) * (size.width * 0.18);
    final double y1 = baseCentroY1 + math.cos(baseAngle) * 65;
    final double radio1 = 340 + math.sin(baseAngle * 2) * 35;

    final Paint paintLava1 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF9D4EDD).withOpacity(0.32),
          const Color(0xFF7B2CBF).withOpacity(0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(x1, y1), radius: radio1));
    canvas.drawCircle(Offset(x1, y1), radio1, paintLava1);

    // Masa 2: Cian XL
    final double x2 = size.width * 0.65 - math.cos(baseAngle) * (size.width * 0.22);
    final double y2 = baseCentroY2 + math.sin(baseAngle * 2) * 80;
    final double radio2 = 400 + math.cos(baseAngle * 2) * 35;

    final Paint paintLava2 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF00F5D4).withOpacity(0.25),
          const Color(0xFF00BBF9).withOpacity(0.04),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(x2, y2), radius: radio2));
    canvas.drawCircle(Offset(x2, y2), radio2, paintLava2);

    // Masa 3: Onda gravitatoria central
    final double x3 = size.width * 0.5 + math.sin(baseAngle * 2) * 50;
    final double y3 = size.height * 0.5 + math.sin(baseAngle * 3) * (size.height * 0.15);
    final double radio3 = 150 + math.cos(baseAngle * 2) * 20;

    final Paint paintLava3 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF00BBF9).withOpacity(0.12),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(x3, y3), radius: radio3));
    canvas.drawCircle(Offset(x3, y3), radio3, paintLava3);
  }

  @override
  bool shouldRepaint(covariant AdvancedLavaTexturePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.tecladoAbierto != tecladoAbierto;
  }
}