import 'dart:convert'; // 👈 Crucial para decodificar la foto Base64
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:forrajeria_anton_envios/client/screens/productos_screen.dart';
import 'package:forrajeria_anton_envios/client/screens/carrito_screen.dart';
import 'package:forrajeria_anton_envios/client/screens/pedidos_screen.dart'; // 🚀 NUEVO
import 'package:forrajeria_anton_envios/client/screens/mi_perfil_screen.dart'; // 🚀 NUEVO
import '../../shared/utils/calculador_repartos.dart';

class MenuPrincipalScreen extends StatefulWidget {
  const MenuPrincipalScreen({super.key});

  @override
  State<MenuPrincipalScreen> createState() => _MenuPrincipalScreenState();
}

class _MenuPrincipalScreenState extends State<MenuPrincipalScreen> {
  int _indiceActual = 0; // Controla qué vista se está mostrando

  @override
  Widget build(BuildContext context) {
    // 📨 Captura de argumentos enviados desde el Login / Primeros Pasos
    final Map<String, dynamic>? datosUsuario =
    ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    // Dependiendo del índice, renderizamos la Home nativa, el Historial o el Perfil
    final List<Widget> pantallas = [
      _buildHomeNativa(context, datosUsuario), // Índice 0: Tu Home original de categorías
      const PedidosScreen(),                    // Índice 1: Historial conectado a Postgres
      const MiPerfilScreen(),                   // Índice 2: Formulario de persistencia local
    ];

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        // Unificación del fondo degradado corporativo
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xffbfe3f1), // Tu azul claro superior de mockups
              Color(0xfff8f9fa), // Blanco/azulino intermedio
              Color(0xffa1c4fd), // Azul suave inferior
            ],
          ),
        ),
        child: SafeArea(
          // IndexedStack mantiene vivo el estado (scrolls, filtros) al cambiar entre solapas
          child: IndexedStack(
            index: _indiceActual,
            children: pantallas,
          ),
        ),
      ),
      // 📱 BARRA DE NAVEGACIÓN INFERIOR UNIFICADA (Estilo exacto de tu maqueta)
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  // =========================================================================
  // 🏡 CONTENEDOR 1: Tu Home original con Categorías y Barra de Búsqueda
  // =========================================================================
  Widget _buildHomeNativa(BuildContext context, Map<String, dynamic>? datosUsuario) {
    String nombreCompleto = datosUsuario?['Nombre'] ?? datosUsuario?['nombre'] ?? 'Cliente';
    String fotoBase64 = datosUsuario?['FotoPerfil'] ?? datosUsuario?['fotoPerfil'] ?? datosUsuario?['foto_perfil'] ?? '';
    String direccionUsuario = datosUsuario?['Direccion'] ?? datosUsuario?['direccion'] ?? 'Dirección no especificada';

    String primerNombre = nombreCompleto.trim().split(' ').first;

    if (primerNombre.isNotEmpty) {
      primerNombre = primerNombre[0].toUpperCase() + primerNombre.substring(1).toLowerCase();
    }

    final proximoReparto = CalculadorRepartos.obtenerProximoReparto();

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 26.0, vertical: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),

                // Cabecera con Identidad y Foto Real
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: const Color(0xff0d1b2a).withOpacity(0.1),
                      backgroundImage: fotoBase64.isNotEmpty
                          ? MemoryImage(base64Decode(fotoBase64))
                          : null,
                      child: fotoBase64.isEmpty
                          ? const Icon(Icons.person, color: Color(0xff0d1b2a), size: 30)
                          : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hola, $primerNombre',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Color(0xff0d1b2a),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  direccionUsuario,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: Color(0xff2d3748),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(Icons.arrow_drop_down, color: Color(0xff0d1b2a)),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // 🛒 BOTÓN FLOTANTE AL CARRITO (Acceso rápido arriba a la derecha)
                    IconButton(
                      icon: const Icon(Icons.shopping_cart_outlined, color: Color(0xff061a37), size: 28),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const CarritoScreen()),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 30),

                // Barra de Búsqueda Operativa
                Container(
                  height: 58,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: TextField(
                    style: const TextStyle(color: Color(0xff0d1b2a), fontSize: 16),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (value) {
                      String termino = value.trim();
                      if (termino.isEmpty) return;

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProductosScreen(
                            familia: 'BUSQUEDA',
                            terminoBusqueda: termino,
                          ),
                        ),
                      );
                    },
                    decoration: InputDecoration(
                      hintText: 'Buscar productos en la forrajería...',
                      hintStyle: const TextStyle(color: Color(0xff758a9f), fontSize: 16),
                      prefixIcon: const Icon(Icons.search, color: Color(0xff0d1b2a), size: 24),
                      filled: true,
                      fillColor: Colors.transparent,
                      contentPadding: const EdgeInsets.symmetric(vertical: 18),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: const BorderSide(color: Color(0xff0d1b2a), width: 1.8),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: const BorderSide(color: Color(0xff008f7a), width: 2.2),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Banner de Próximo Reparto
                _buildTarjetaCrystal(
                  child: Padding(
                    padding: const EdgeInsets.all(18.0),
                    child: Row(
                      children: [
                        const Icon(Icons.local_shipping_outlined, color: Color(0xff061a37), size: 30),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Próxima salida programada:',
                                style: TextStyle(fontSize: 13, color: Color(0xff2d3748)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${proximoReparto.diaEntrega} de ${proximoReparto.franjaHoraria}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xff061a37),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                const Text(
                  'Categorías',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xff0d1b2a),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 16),

                // Sección Central de Categorías
                _buildTarjetaCategoria(
                  context: context,
                  tituloVista: 'Alimento',
                  familiaBD: 'ALIMENTO BALANCEADO',
                  icono: '🍖',
                  alto: 150,
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _buildTarjetaCategoria(
                        context: context,
                        tituloVista: 'Limpieza',
                        familiaBD: 'ART. LIMPIEZA',
                        icono: '🧹',
                        alto: 130,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTarjetaCategoria(
                        context: context,
                        tituloVista: 'Hogar / Varios',
                        familiaBD: 'VARIOS',
                        icono: '🪵',
                        alto: 130,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // 🎨 COMPONENTES ESTILÍSTICOS (Crystal & Tarjetas)
  // =========================================================================
  Widget _buildTarjetaCrystal({required Widget child}) {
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
          child: child,
        ),
      ),
    );
  }

  Widget _buildTarjetaCategoria({
    required BuildContext context,
    required String tituloVista,
    required String familiaBD,
    required String icono,
    required double alto
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductosScreen(familia: familiaBD),
          ),
        );
      },
      child: _buildTarjetaCrystal(
        child: Container(
          height: alto,
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(icono, style: const TextStyle(fontSize: 42)),
              const SizedBox(height: 6),
              Text(
                tituloVista,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xff0d1b2a),
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // 🧭 COMPONENTE: Barra Inferior Translúcida unificada
  // =========================================================================
  Widget _buildBottomNavigationBar() {
    return Container(
      padding: const EdgeInsets.only(bottom: 12, left: 16, right: 16, top: 8),
      color: Colors.transparent, // Deja ver el degradado del contenedor de fondo
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            height: 65,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xff0d1b2a).withOpacity(0.15), width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(Icons.home_filled, 'Inicio', _indiceActual == 0, () {
                  setState(() => _indiceActual = 0);
                }),
                _buildNavItem(Icons.assignment_outlined, 'Mis pedidos', _indiceActual == 1, () {
                  setState(() => _indiceActual = 1); // Abre el historial
                }),
                _buildNavItem(Icons.person_outline, 'Mi perfil', _indiceActual == 2, () {
                  setState(() => _indiceActual = 2); // Abre la persistencia local
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icono, String etiqueta, bool activo, VoidCallback onTap) {
    final color = activo ? const Color(0xff061a37) : const Color(0xff0d1b2a).withOpacity(0.4);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: Colors.transparent, // Amplía el área de toque interactiva
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, color: color, size: activo ? 26 : 24),
            const SizedBox(height: 3),
            Text(
              etiqueta,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: activo ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}