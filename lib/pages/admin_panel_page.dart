import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import '../shared/api_service.dart';

class AdminPanelPage extends StatefulWidget {
  const AdminPanelPage({Key? key}) : super(key: key);

  @override
  State<AdminPanelPage> createState() => _AdminPanelPageState();
}

class _AdminPanelPageState extends State<AdminPanelPage> {
  List<dynamic> _productosMaster = []; // Lista original con todos los productos
  List<dynamic> _productosFiltrados = []; // Lista que se muestra en la tabla
  bool _cargandoMesa = false;
  bool _subiendoDbf = false;
  String _mensajeStatus = "";
  final TextEditingController _adminSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarProductosAdmin();
  }

  Future<void> _cargarProductosAdmin() async {
    setState(() => _cargandoMesa = true);
    final datos = await ApiService.obtenerMaestroAdmin();
    setState(() {
      _productosMaster = datos;
      _productosFiltrados = datos; // Al inicio mostramos todo
      _cargandoMesa = false;
      // Si ya había texto en el buscador, reaplica el filtro al recargar
      if (_adminSearchController.text.isNotEmpty) {
        _filtrarProductosLocal(_adminSearchController.text);
      }
    });
  }

  // Filtra los productos en tiempo real sin saturar la base de datos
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
          Uri.parse('http://localhost:8080/api/productos/importar'),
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
      backgroundColor: const Color(0xfff1f3f5),
      appBar: AppBar(
        title: const Text('Panel de Control - Forrajería Antón', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xff2d3748), // Estilo industrial oscuro
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // SECCIÓN SUPERIOR: SELECCIÓN DE ARCHIVO DBF
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: _subiendoDbf ? null : _seleccionarYSubirDBF,
                    icon: const Icon(Icons.cloud_upload),
                    label: Text(_subiendoDbf ? "Sincronizando..." : "Actualizar desde DBF (FoxPro)"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Text(
                      _mensajeStatus,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _mensajeStatus.contains("éxito") ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                  Text("Total Maestro: ${_productosMaster.length} arts.", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xff2d3748)))
                ],
              ),
            ),
            const SizedBox(height: 24),

            // BARRA DE BÚSQUEDA DEL ADMINISTRADOR
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.withOpacity(0.3)),
              ),
              child: TextField(
                controller: _adminSearchController,
                onChanged: (value) => _filtrarProductosLocal(value), // Filtra al instante
                decoration: const InputDecoration(
                  hintText: 'Buscar por código, descripción o familia en el maestro...',
                  hintStyle: TextStyle(color: Colors.grey),
                  prefixIcon: Icon(Icons.search, color: Color(0xff2d3748)),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // SECCIÓN INFERIOR: TABLA DE PRODUCTOS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Maestro Completo de Artículos", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xff2d3748))),
                if (_adminSearchController.text.isNotEmpty)
                  Text("Encontrados: ${_productosFiltrados.length}", style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                ),
                child: _cargandoMesa
                    ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Color(0xff2d3748))))
                    : _productosFiltrados.isEmpty
                    ? const Center(child: Text('No se encontraron artículos en el maestro.', style: TextStyle(fontSize: 16, color: Colors.grey)))
                    : ListView.separated(
                  itemCount: _productosFiltrados.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final p = _productosFiltrados[index];
                    bool esActivo = p['activo'] ?? false;

                    return ListTile(
                      leading: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xfff1f3f5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          p['codigo'] ?? '',
                          style: const TextStyle(fontFamily: 'Courier', fontWeight: FontWeight.bold, color: Color(0xff2d3748)),
                        ),
                      ),
                      title: Text(p['nombre'] ?? '', style: const TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: Text("${p['familia']} • \$${p['precio']}", style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      trailing: Switch(
                        value: esActivo,
                        activeColor: const Color(0xff008f7a),
                        onChanged: (nuevoEstado) async {
                          // Impacta la baja lógica en Postgres de una
                          bool ok = await ApiService.cambiarEstadoProducto(p['codigo'], nuevoEstado);
                          if (ok) {
                            setState(() {
                              p['activo'] = nuevoEstado;
                            });

                            // Buscamos también el producto en la lista máster para mantener sincronizados los estados
                            final indexMaster = _productosMaster.indexWhere((element) => element['codigo'] == p['codigo']);
                            if (indexMaster != -1) {
                              _productosMaster[indexMaster]['activo'] = nuevoEstado;
                            }
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}