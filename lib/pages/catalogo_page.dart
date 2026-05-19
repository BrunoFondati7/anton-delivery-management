import 'package:flutter/material.dart';
import '../shared/api_service.dart'; // Ajustá la ruta según tu proyecto
import 'admin_panel_page.dart';     // Importante para abrir el panel centralizado

class CatalogoPage extends StatefulWidget {
  const CatalogoPage({Key? key}) : super(key: key);

  @override
  State<CatalogoPage> createState() => _CatalogoPageState();
}

class _CatalogoPageState extends State<CatalogoPage> {
  List<dynamic> _productos = [];
  bool _cargando = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _realizarBusqueda(""); // Carga inicial con el catálogo completo de activos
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
      backgroundColor: const Color(0xfff8f9fa),
      appBar: AppBar(
        title: const Text(
          'Forrajería Antón - Catálogo',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
        backgroundColor: const Color(0xff008f7a),
        elevation: 0,
        // BOTÓN DE ACCESO AL PANEL DE CONTROL UNIFICADO
        actions: [
          IconButton(
            icon: const Icon(Icons.admin_panel_settings, color: Colors.white),
            tooltip: "Panel de Control Interno",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AdminPanelPage()),
              ).then((_) {
                // Al volver del panel de administración, refresca el catálogo público
                // por si diste de baja o alta algún producto desde el switch.
                _realizarBusqueda(_searchController.text);
              });
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // BARRA DE BÚSQUEDA MINIMALISTA
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => _realizarBusqueda(value), // Busca en tiempo real mientras escribe
                decoration: const InputDecoration(
                  hintText: 'Buscar alimento, accesorio, marca...',
                  hintStyle: TextStyle(color: Colors.grey),
                  prefixIcon: Icon(Icons.search, color: Color(0xff008f7a)),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // RESULTADOS EN GRID DINÁMICO
            Expanded(
              child: _cargando
                  ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Color(0xff008f7a))))
                  : _productos.isEmpty
                  ? const Center(child: Text('No se encontraron productos.', style: TextStyle(fontSize: 16, color: Colors.grey)))
                  : GridView.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 320, // Ajuste fluido para pantallas web
                  childAspectRatio: 4 / 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: _productos.length,
                itemBuilder: (context, index) {
                  final p = _productos[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.withOpacity(0.2)),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Badge de la Familia / Categoría
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xff008f7a).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                p['familia'] ?? 'GENERAL',
                                style: const TextStyle(color: Color(0xff008f7a), fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              p['nombre'] ?? '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xff2d3748)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Cód: ${p['codigo']}',
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                        // PRECIO DESTACADO
                        Text(
                          '\$${p['precio']}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xffe67e22)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}