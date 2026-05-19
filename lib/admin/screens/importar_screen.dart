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

class _ImportarScreenState extends State<ImportarScreen> {
  Uint8List? _fileBytes;
  String? _fileName;
  bool _isLoading = false;
  String _statusMessage = 'Seleccioná el archivo DBF de precios para actualizar el catálogo.';

  // 📂 Función nativa para levantar el explorador de archivos de Windows/Web
  Future<void> _seleccionarArchivo() async {
    try {
      // 1. Abrimos el selector pidiéndole explícitamente que cargue los bytes en memoria
      FilePickerResult? result = await FilePicker.pickFiles( // Se usa .pickFiles en las últimas versiones
        type: FileType.any,
        withData: true, // Vital para Flutter Web: extrae los bytes del navegador
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;

        // 2. En la Web, los bytes vienen directo acá adentro sin dar vueltas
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

    // Le pegamos al backend enviando el archivo real
    String resultado = await ApiService.importarDbf(_fileBytes!, _fileName!);

    setState(() {
      _isLoading = false;
      _statusMessage = resultado;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Panel Administrativo', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xff0d1b2a))),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xff0d1b2a)),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        // Mismo fondo degradado unificado que la app del cliente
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                const Text(
                  "Actualizar Catálogo",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xff0d1b2a)),
                ),
                const SizedBox(height: 6),
                const Text(
                  "Sincronizá el maestro de artículos online con el archivo .DBF de facturación de tu sistema de escritorio.",
                  style: TextStyle(fontSize: 14, color: Colors.black54, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 24),

                // 📦 CONTENEDOR CENTRAL ESTILO CRYSTAL GLASSMORPHISM
                Expanded(
                  child: Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(maxWidth: 480),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xff0d1b2a).withOpacity(0.14), width: 1.8),
                          ),
                          padding: const EdgeInsets.all(28.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.storage_rounded, size: 58, color: Color(0xff061a37)),
                              const SizedBox(height: 16),

                              // Botón 1: Explorador de Archivos Nativo
                              OutlinedButton.icon(
                                onPressed: _isLoading ? null : _seleccionarArchivo,
                                icon: const Icon(Icons.file_open_outlined, color: Color(0xff061a37)),
                                label: const Text('Buscar Archivo .DBF', style: TextStyle(color: Color(0xff061a37), fontWeight: FontWeight.bold)),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Color(0xff061a37), width: 1.5),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Muestra estética del nombre del archivo activo
                              Text(
                                _fileName != null ? 'Seleccionado: $_fileName' : 'Ningún archivo seleccionado',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: _fileName != null ? FontWeight.bold : FontWeight.normal,
                                  color: _fileName != null ? const Color(0xff0d1b2a) : Colors.black45,
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Divider(color: Colors.black12),
                              const SizedBox(height: 16),

                              // Botón 2: Lanzamiento del proceso HTTP a Java
                              _isLoading
                                  ? const CircularProgressIndicator(color: Colors.orange)
                                  : SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: _fileBytes != null ? _procesarImportacion : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xff061a37),
                                    disabledBackgroundColor: const Color(0xff061a37).withOpacity(0.2),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    elevation: 0,
                                  ),
                                  child: const Text(
                                    'Iniciar Actualización Masiva',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Consola/Mensaje de Respuesta de Spring Boot
                              Text(
                                _statusMessage,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: _statusMessage.contains('Error') || _statusMessage.contains('Falla')
                                      ? Colors.redAccent
                                      : const Color(0xff008f7a),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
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
      ),
    );
  }
}