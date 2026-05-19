import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cross_file/cross_file.dart'; // Habilita la lectura compatible de bytes
import '../../shared/controllers/productos_controller.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final productosCtrl = ProductosController();
  final _buscadorController = TextEditingController();
  String _nombreArchivoSeleccionado = "Ningún archivo seleccionado";
  String? _rutaArchivo;

  @override
  void initState() {
    super.initState();
    productosCtrl.inicializar(); // Inicializa el listado maestro de productos
  }

  // Función para abrir el explorador de archivos del sistema
  void _seleccionarArchivoDBF() async {
    // SOLUCIÓN: Invocación directa a la clase sin pasar por getters intermedios
    FilePickerResult? result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['dbf'], // Filtro estricto para archivos de Forrajería
    );

    if (result != null) {
      setState(() {
        _nombreArchivoSeleccionado = result.files.single.name;
        _rutaArchivo = result.files.single.path;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
            "Panel de Control - Forrajería Anton",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
        ),
        backgroundColor: const Color(0xFF00468C),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // 1. CONTROL DE RECEPCIÓN Y PARSEO DE ARCHIVO BINARIO DBF
          Container(
            padding: const EdgeInsets.all(20),
            color: const Color(0xFF00468C).withValues(alpha: 0.1),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.file_present, size: 40, color: Color(0xFF00468C)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                              "Sincronizar Catálogo Local",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0A2540))
                          ),
                          const SizedBox(height: 4),
                          Text(
                              _nombreArchivoSeleccionado,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: _rutaArchivo != null ? FontWeight.bold : FontWeight.normal,
                                  color: _rutaArchivo != null ? const Color(0xFF00468C) : Colors.black54
                              )
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF00468C),
                        side: const BorderSide(color: Color(0xFF00468C)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _seleccionarArchivoDBF,
                      child: const Text("Buscar .dbf"),
                    ),
                  ],
                ),
                if (_rutaArchivo != null || _nombreArchivoSeleccionado != "Ningún archivo seleccionado")
                  Padding(
                    padding: const EdgeInsets.only(top: 12.0),
                    child: SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00468C),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          if (_rutaArchivo != null) {
                            // Extrae la ráfaga de bytes reales para alimentar el DbfParser
                            final fileBytes = await XFile(_rutaArchivo!).readAsBytes();
                            productosCtrl.procesarArchivoDbf(fileBytes);

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('¡$_nombreArchivoSeleccionado procesado masivamente!'),
                                backgroundColor: const Color(0xFF00468C),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Error: No se pudo obtener la ruta física del archivo.'),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.cloud_upload),
                        label: const Text("Subir y Procesar Cambios"),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 2. BUSCADOR INTERNO CON FILTRADO EN TIEMPO REAL
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _buscadorController,
              onChanged: (value) => productosCtrl.filtrarProductos(value),
              decoration: InputDecoration(
                hintText: "Buscar producto por nombre o código...",
                prefixIcon: const Icon(Icons.search, color: Color(0xFF00468C)),
                suffixIcon: _buscadorController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _buscadorController.clear();
                    productosCtrl.filtrarProductos("");
                    setState(() {});
                  },
                )
                    : null,
                filled: true,
                fillColor: Colors.grey.withValues(alpha: 0.1),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),

          // 3. GRILA DINÁMICA DE PRODUCTOS DE BAJA LÓGICA
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: productosCtrl.listaProductos,
              builder: (context, productos, child) {
                if (productos.isEmpty) {
                  return const Center(
                    child: Text("No se encontraron productos que coincidan."),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: productos.length,
                  itemBuilder: (context, index) {
                    final p = productos[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.black.withValues(alpha: 0.1)),
                      ),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                              p.codigo,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0A2540))
                          ),
                        ),
                        title: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          "\$${p.precio.toStringAsFixed(0)} | Familia: ${p.familia}",
                          style: TextStyle(color: p.activo ? Colors.black54 : Colors.redAccent),
                        ),
                        trailing: Switch(
                          value: p.activo,
                          activeThumbColor: const Color(0xFF00468C),
                          onChanged: (_) {
                            productosCtrl.cambiarEstadoProducto(p.codigo);
                            setState(() {});
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}