import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import '../shared/api_service.dart';

class AdminPanelPage extends StatefulWidget {
  const AdminPanelPage({Key? key}) : super(key: key);

  @override
  State<AdminPanelPage> createState() => _AdminPanelPageState();
}

// 🎬 INYECTADO: TickerProviderStateMixin para el motor permanente de Glowings Vivos
class _AdminPanelPageState extends State<AdminPanelPage> with TickerProviderStateMixin {
  List<dynamic> _productosMaster = []; // Lista original con todos los productos
  List<dynamic> _productosFiltrados = []; // Lista que se muestra en la tabla
  bool _cargandoMesa = false;
  bool _subiendoDbf = false;
  String _mensajeStatus = "";
  final TextEditingController _adminSearchController = TextEditingController();

  // 🎬 CONTROLADORES DE ANIMACIÓN
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _cargarProductosAdmin();

    // 🪐 CONFIGURACIÓN DEL GLOW VIVO (Oscilación infinita relajante anti-reflejo)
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
    _glowController.dispose(); // 🚀 Limpieza del ticker
    _adminSearchController.dispose();
    super.dispose();
  }

  Future<void> _cargarProductosAdmin() async {
    setState(() => _cargandoMesa = true);
    final datos = await ApiService.obtenerMaestroAdmin();
    setState(() {
      _productosMaster = datos;
      _productosFiltrados = datos; // Al inicio mostramos todo
      _cargandoMesa = false;
      if (_adminSearchController.text.isNotEmpty) {
        _filtrarProductosLocal(_adminSearchController.text);
      }
    });
  }

  void _filtrarProductosLocal(String termino) {
    if (termino.isEmpty) {
      setState(() {
        _productosFiltrados = _productosMaster;
      });
    } else {
      final terminoLower = termino.toLowerCase();
      setState(() {
        _productosFiltrados = _productosMaster.where((p) {
          final nombre = (p['nombre'] ?? '').toString().toLowerCase();
          final codigo = (p['codigo'] ?? '').toString().toLowerCase();
          final familia = (p['familia'] ?? '').toString().toLowerCase();

          return nombre.contains(terminoLower) ||
              codigo.contains(terminoLower) ||
              familia.contains(terminoLower);
        }).toList();
      });
    }
  }

  Future<void> _seleccionarYSubirDBF() async {
    setState(() {
      _subiendoDbf = true;
      _mensajeStatus = "Procesando archivo...";
    });

    FilePickerResult? result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['dbf'],
    );

    if (result != null && result.files.first.bytes != null) {
      try {
        var request = http.MultipartRequest(
          'POST',
          Uri.parse('https://forrajeria-anton-backend.onrender.com/api/productos/importar'),
        );

        request.files.add(http.MultipartFile.fromBytes(
          'file',
          result.files.first.bytes!,
          filename: result.files.first.name,
        ));

        var response = await request.send();
        if (response.statusCode == 200) {
          setState(() => _mensajeStatus = "¡Importación masiva finalizada con éxito!");
          _cargarProductosAdmin();
        } else {
          setState(() => _mensajeStatus = "Error al procesar el archivo DBF.");
        }
      } catch (e) {
        setState(() => _mensajeStatus = "Error de conexión: $e");
      }
    }
    setState(() => _subiendoDbf = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF040712), // 🌙 Base oscura unificada anti-reflejo
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Consola de Control - Maestro', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5)),
        backgroundColor: Colors.white.withOpacity(0.01),
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(color: Colors.transparent),
          ),
        ),
        shape: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.06), width: 1)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          // 🪐 GLOW VIVO 1: Foco Violeta superior izquierdo
          ScaleTransition(
            scale: _glowAnimation,
            child: Positioned(
              top: -60,
              left: -60,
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

          // 🪐 GLOW VIVO 2: Foco Azul Eléctrico en la sección central
          ScaleTransition(
            scale: _glowAnimation,
            child: Positioned(
              top: MediaQuery.of(context).size.height * 0.25,
              right: -80,
              child: Container(
                width: 420,
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF2F80ED).withOpacity(0.22),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // SECCIÓN SUPERIOR: SELECCIÓN DE ARCHIVO DBF EN VIDRIO LÍQUIDO
                  _buildTarjetaCrystal(
                    radio: 18,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: _subiendoDbf ? null : _seleccionarYSubirDBF,
                            icon: const Icon(Icons.cloud_upload),
                            label: Text(_subiendoDbf ? "Sincronizando..." : "Actualizar desde DBF (FoxPro)"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2F80ED),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 4,
                              shadowColor: const Color(0xFF2F80ED).withOpacity(0.3),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Text(
                              _mensajeStatus,
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _mensajeStatus.contains("éxito") ? const Color(0xFF00D2FF) : Colors.redAccent,
                                  shadows: [
                                    Shadow(
                                      color: _mensajeStatus.contains("éxito") ? const Color(0xFF00D2FF).withOpacity(0.3) : Colors.redAccent.withOpacity(0.3),
                                      blurRadius: 6,
                                    )
                                  ]
                              ),
                            ),
                          ),
                          Text(
                              "Total Maestro: ${_productosMaster.length} arts.",
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white70, letterSpacing: 0.3)
                          )
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // BARRA DE BÚSQUEDA LIQUID GLASS
                  _buildTarjetaCrystal(
                    radio: 16,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: TextField(
                        controller: _adminSearchController,
                        onChanged: (value) => _filtrarProductosLocal(value),
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                        decoration: InputDecoration(
                          hintText: 'Buscar por código, descripción o familia en el maestro...',
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
                          prefixIcon: Icon(Icons.search, color: Colors.white.withOpacity(0.5), size: 22),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ENCABEZADO DE TABLA
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Maestro Completo de Artículos", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.3)),
                      if (_adminSearchController.text.isNotEmpty)
                        Text("Encontrados: ${_productosFiltrados.length}", style: const TextStyle(color: Color(0xFF00D2FF), fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // TABLA DE PRODUCTOS EN ESTRUCTURA CRISTALIZADA
                  Expanded(
                    child: _buildTarjetaCrystal(
                      radio: 18,
                      child: _cargandoMesa
                          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2F80ED)))
                          : _productosFiltrados.isEmpty
                          ? Center(child: Text('No se encontraron artículos en el maestro.', style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.4))))
                          : ListView.separated(
                        itemCount: _productosFiltrados.length,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        separatorBuilder: (context, index) => Divider(height: 1, color: Colors.white.withOpacity(0.04)),
                        itemBuilder: (context, index) {
                          final p = _productosFiltrados[index];
                          bool esActivo = p['activo'] ?? false;

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            leading: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.03),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.white.withOpacity(0.06)),
                              ),
                              child: Text(
                                p['codigo'] ?? '',
                                style: const TextStyle(fontFamily: 'Courier', fontWeight: FontWeight.bold, color: Color(0xFF00D2FF), letterSpacing: 0.5),
                              ),
                            ),
                            title: Text(p['nombre'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFFE2E8F0), fontSize: 14)),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 2.0),
                              child: Text("${p['familia']} • \$${p['precio']}", style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13, fontWeight: FontWeight.w500)),
                            ),
                            trailing: Theme(
                              data: Theme.of(context).copyWith(canvasColor: Colors.transparent),
                              child: Switch(
                                value: esActivo,
                                activeThumbColor: Colors.white,
                                activeTrackColor: const Color(0xFF2F80ED), // Resalta en azul Zentra activo
                                inactiveThumbColor: Colors.white.withOpacity(0.3),
                                inactiveTrackColor: Colors.white.withOpacity(0.08),
                                trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
                                  return Colors.transparent; // Elimina contornos toscos M3
                                }),
                                onChanged: (nuevoEstado) async {
                                  bool ok = await ApiService.cambiarEstadoProducto(p['codigo'], nuevoEstado);
                                  if (ok) {
                                    setState(() {
                                      p['activo'] = nuevoEstado;
                                    });

                                    final indexMaster = _productosMaster.indexWhere((element) => element['codigo'] == p['codigo']);
                                    if (indexMaster != -1) {
                                      _productosMaster[indexMaster]['activo'] = nuevoEstado;
                                    }
                                  }
                                },
                              ),
                            ),
                          );
                        },
                      ),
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

  // Estructura contenedora Liquid Glass unificada
  Widget _buildTarjetaCrystal({required Widget child, double radio = 22}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(radio),
            border: Border.all(color: Colors.white.withOpacity(0.07), width: 1.1),
          ),
          child: child,
        ),
      ),
    );
  }
}