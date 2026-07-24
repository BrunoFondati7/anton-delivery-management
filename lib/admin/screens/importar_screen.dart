import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:forrajeria_anton_envios/shared/api_service.dart'; //

class ImportarScreen extends StatefulWidget {
  const ImportarScreen({super.key});

  @override
  State<ImportarScreen> createState() => _ImportarScreenState();
}

// 🎬 INYECTADO: TickerProviderStateMixin para mantener los orbes vivos en el monitor de la oficina
class _ImportarScreenState extends State<ImportarScreen> with TickerProviderStateMixin {
  Uint8List? _fileBytes;
  String? _fileName;
  bool _isLoading = false;
  String _statusMessage = 'Seleccioná el archivo DBF de precios para actualizar el catálogo.';

  // 🎬 CONTROLADORES DE ANIMACIÓN PARA EL GLOW VIVO
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();

    // 🪐 CONFIGURACIÓN DEL GLOW VIVO (Oscilación infinita anti-reflejo)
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
    super.dispose();
  }

  // 📂 Función nativa para levantar el explorador de archivos de Windows/Web
  Future<void> _seleccionarArchivo() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.any,
        withData: true, // Vital para Flutter Web: extrae los bytes del navegador
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        Uint8List? bytes = file.bytes;

        if (bytes != null) {
          setState(() {
            _fileBytes = bytes;
            _fileName = file.name;
            _statusMessage = 'Archivo listo para sincronizar. (${(bytes.length / 1024).toStringAsFixed(1)} KB)';
          });
        } else {
          setState(() {
            _statusMessage = 'Error: No se pudieron leer los bytes de ${file.name}.';
          });
        }
      } else {
        setState(() {
          _statusMessage = 'Sincronización cancelada por el usuario.';
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error al abrir el archivo: $e';
      });
    }
  }

  // 🚀 Función que conecta con el ApiService para mandar los datos a Spring Boot
  Future<void> _procesarImportacion() async {
    if (_fileBytes == null || _fileName == null) return;

    setState(() {
      _isLoading = true;
      _statusMessage = 'Procesando archivo masivo e impactando en PostgreSQL...';
    });

    String resultado = await ApiService.importarDbf(_fileBytes!, _fileName!);

    setState(() {
      _isLoading = false;
      _statusMessage = resultado;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF040712), // 🌙 Base oscura anti-reflejo oficina
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Panel Administrativo', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5)),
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
          // 🪐 GLOW VIVO 1: Orbe Cian arriba a la izquierda cruzando textos primarios
          ScaleTransition(
            scale: _glowAnimation,
            child: Positioned(
              top: -40,
              left: -40,
              child: Container(
                width: 380,
                height: 380,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF00D2FF).withOpacity(0.2), // Cian Neón translúcido
                      const Color(0xFF00D2FF).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 🪐 GLOW VIVO 2: Orbe Azul Eléctrico abajo a la derecha tiñe botones de acción
          ScaleTransition(
            scale: _glowAnimation,
            child: Positioned(
              bottom: -60,
              right: -60,
              child: Container(
                width: 400,
                height: 400,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF2F80ED).withOpacity(0.24), // Azul Zentra puro
                      const Color(0xFF2F80ED).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // CAPA DE CONTENIDO FLOTANTE
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  const Text(
                    "Actualizar Catálogo",
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Sincronizá el maestro de artículos online con el archivo .DBF de facturación de tu sistema de escritorio.",
                    style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.4), fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 28),

                  // 📦 CONTENEDOR CENTRAL ESTILO LIQUID GLASS
                  Expanded(
                    child: Center(
                      child: _buildTarjetaCrystal(
                        radio: 24,
                        child: Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(maxWidth: 480),
                          padding: const EdgeInsets.all(28.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.storage_rounded, size: 54, color: Color(0xFF00D2FF)), // Detalle cian
                              const SizedBox(height: 20),

                              // Botón 1: Explorador de Archivos Cristalizado
                              OutlinedButton.icon(
                                onPressed: _isLoading ? null : _seleccionarArchivo,
                                icon: const Icon(Icons.file_open_outlined, color: Colors.white70),
                                label: const Text('Buscar Archivo .DBF', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: Colors.white.withOpacity(0.12), width: 1.2),
                                  backgroundColor: Colors.white.withOpacity(0.02),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Muestra estética del nombre del archivo activo
                              Text(
                                _fileName != null ? 'Seleccionado: $_fileName' : 'Ningún archivo seleccionado',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: _fileName != null ? FontWeight.bold : FontWeight.normal,
                                  color: _fileName != null ? const Color(0xFFE2E8F0) : Colors.white.withOpacity(0.3),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Divider(color: Colors.white.withOpacity(0.06)),
                              const SizedBox(height: 20),

                              // Botón 2: Lanzamiento del proceso HTTP a Java estilo Azul Zentra
                              _isLoading
                                  ? const CircularProgressIndicator(color: Color(0xFF2F80ED))
                                  : SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: _fileBytes != null ? _procesarImportacion : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2F80ED),
                                    disabledBackgroundColor: Colors.white.withOpacity(0.04),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    elevation: _fileBytes != null ? 8 : 0,
                                    shadowColor: const Color(0xFF2F80ED).withOpacity(0.3),
                                  ),
                                  child: Text(
                                    'Iniciar Actualización Masiva',
                                    style: TextStyle(
                                        color: _fileBytes != null ? Colors.white : Colors.white.withOpacity(0.2),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        letterSpacing: 0.3
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Consola de Respuesta de Spring Boot con Brillo
                              Text(
                                _statusMessage,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: _statusMessage.contains('Error') || _statusMessage.contains('Falla')
                                      ? Colors.redAccent.withOpacity(0.9)
                                      : const Color(0xFF00D2FF), // Cian Neón para respuestas exitosas
                                  fontWeight: FontWeight.w600,
                                  shadows: [
                                    Shadow(
                                      color: _statusMessage.contains('Error') || _statusMessage.contains('Falla')
                                          ? Colors.redAccent.withOpacity(0.3)
                                          : const Color(0xFF00D2FF).withOpacity(0.3),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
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
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(radio),
            border: Border.all(color: Colors.white.withOpacity(0.08), width: 1.1),
          ),
          child: child,
        ),
      ),
    );
  }
}