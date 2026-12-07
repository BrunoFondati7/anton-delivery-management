import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/producto.dart';
import '../api_service.dart';

class ProductosController {
  static final ProductosController _instancia = ProductosController._interno();

  factory ProductosController() => _instancia;

  ProductosController._interno();

  static const String _hostBackend = 'forrajeria-anton-backend.onrender.com';

  final List<Producto> _todosLosProductos = [];
  final ValueNotifier<List<Producto>> listaProductos = ValueNotifier([]);
  String _busquedaActual = "";

  Future<void> inicializar() async {
    try {
      _todosLosProductos.clear();
      debugPrint(
        "Iniciando descarga del maestro completo para administración desde Render... ⏳",
      );

      final url = Uri.https(_hostBackend, '/api/productos/admin');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> jsonProductos = json.decode(response.body);

        for (var item in jsonProductos) {
          _todosLosProductos.add(
            Producto(
              codigo: item['codigo']?.toString() ?? '',
              nombre: item['nombre']?.toString() ?? 'Sin nombre',
              precio: ((item['precio'] ?? 0) as num).toDouble(),
              familia: item['familia']?.toString() ?? 'VARIOS',
              activo: item['activo'] == true,
            ),
          );
        }

        _aplicarFiltros();
        debugPrint(
          "¡Catálogo completo sincronizado! Total de artículos en panel admin: ${_todosLosProductos.length}",
        );
      } else {
        debugPrint(
          "Error al obtener catálogo de administración: ${response.statusCode}",
        );
      }
    } catch (e) {
      debugPrint("Error crítico al unificar el catálogo general en el panel: $e");
    }
  }

  Future<void> filtrarProductos(String consulta) async {
    _busquedaActual = consulta.trim().toLowerCase();

    if (_busquedaActual.isEmpty) {
      _aplicarFiltros();
      return;
    }

    try {
      final url = Uri.https(
        _hostBackend,
        '/api/productos/buscar',
        {
          'termino': _busquedaActual,
          'esAdmin': 'true',
        },
      );
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> jsonProductos = json.decode(response.body);
        final List<Producto> resultadosBusqueda = [];

        for (var item in jsonProductos) {
          resultadosBusqueda.add(
            Producto(
              codigo: item['codigo']?.toString() ?? '',
              nombre: item['nombre']?.toString() ?? 'Sin nombre',
              precio: ((item['precio'] ?? 0) as num).toDouble(),
              familia: item['familia']?.toString() ?? 'VARIOS',
              activo: item['activo'] == true,
            ),
          );
        }

        listaProductos.value = resultadosBusqueda;
      } else {
        _aplicarFiltros();
      }
    } catch (e) {
      debugPrint("Error en el buscador asincrónico del admin: $e");
      _aplicarFiltros();
    }
  }

  void _aplicarFiltros() {
    if (_busquedaActual.isEmpty) {
      listaProductos.value = List.from(_todosLosProductos);
    } else {
      listaProductos.value = _todosLosProductos.where((p) {
        return p.nombre.toLowerCase().contains(_busquedaActual) ||
            p.codigo.toLowerCase().contains(_busquedaActual);
      }).toList();
    }
  }

  Future<void> cambiarEstadoProducto(dynamic codigo) async {
    final String codigoCodificado = Uri.encodeComponent(codigo.toString().trim());
    final url = Uri.https(
      _hostBackend,
      '/api/productos/$codigoCodificado/cambiar-estado',
    );

    final response = await http.put(
      url,
      headers: {"Content-Type": "application/json"},
    );

    if (response.statusCode != 200) {
      throw Exception("El servidor respondió con código: ${response.statusCode}");
    }
  }

  Future<void> procesarArchivoDbf(Uint8List fileBytes, String fileName) async {
    debugPrint("Iniciando despacho de bytes hacia el servidor de Render...");
    final url = Uri.https(_hostBackend, '/api/productos/importar');

    final request = http.MultipartRequest('POST', url);
    final multipartFile = http.MultipartFile.fromBytes(
      'file',
      fileBytes,
      filename: fileName,
    );

    request.files.add(multipartFile);
    final response = await request.send();

    if (response.statusCode == 200) {
      debugPrint("¡Sincronización remota completada con éxito en PostgreSQL!");
      await inicializar();
    } else {
      throw Exception(
        "Error en el servidor de Render. Código recibido: ${response.statusCode}",
      );
    }
  }
}