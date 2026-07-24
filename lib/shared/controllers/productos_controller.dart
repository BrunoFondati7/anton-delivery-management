import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/producto.dart';
import '../api_service.dart'; // Conectamos con tu ApiService

class ProductosController {
  static final ProductosController _instancia = ProductosController._interno();

  factory ProductosController() => _instancia;

  ProductosController._interno();

  // El maestro original almacena absolutamente todo el catálogo real de Postgres
  final List<Producto> _todosLosProductos = [];

  // Esta es la lista reactiva que la interfaz va a escuchar
  final ValueNotifier<List<Producto>> listaProductos = ValueNotifier([]);

  // Guardamos el texto de búsqueda actual
  String _busquedaActual = "";

  // 🚀 RECONFIGURADO EFICIENTE: Trae el maestro completo de un solo viaje sin saturar Render con bucles
  Future<void> inicializar() async {
    try {
      _todosLosProductos.clear();
      print("Iniciando descarga del maestro completo para administración desde Render... ⏳");

      // Usamos el endpoint maestro de admin que creamos en Java para traer activos e inactivos juntos
      final url = Uri.parse('https://forrajeria-anton-backend.onrender.com/api/productos/admin');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> jsonProductos = json.decode(response.body);

        for (var json in jsonProductos) {
          _todosLosProductos.add(
            Producto(
              codigo: json['codigo'] ?? '',
              nombre: json['nombre'] ?? 'Sin nombre',
              precio: (json['precio'] ?? 0.0).toDouble(),
              familia: json['familia'] ?? 'VARIOS',
              activo: json['activo'] ?? true, // 🚀 CRUCIAL: Ahora sí mapeamos el estado para el Switch
            ),
          );
        }

        // Sincronizamos y redibujamos el panel con todo el catálogo unificado
        _aplicarFiltros();
        print("¡Catálogo completo sincronizado! Total de artículos en panel admin: ${_todosLosProductos.length}");
      } else {
        print("Error al obtener catálogo de administración: ${response.statusCode}");
      }
    } catch (e) {
      print("Error crítico al unificar el catálogo general en el panel: $e");
    }
  }

  // 🚀 RECONFIGURADO: El buscador interno ahora le pega al endpoint sincronizado con esAdmin=true de Java
  Future<void> filtrarProductos(String consulta) async {
    _busquedaActual = consulta.trim().toLowerCase();

    if (_busquedaActual.isEmpty) {
      // Si limpia el buscador, volvemos a mostrar el maestro completo en memoria
      _aplicarFiltros();
      return;
    }

    try {
      // Le pegamos al endpoint de búsqueda pasándole el flag esAdmin=true para incluir los dados de baja
      final url = Uri.parse('https://forrajeria-anton-backend.onrender.com/api/productos/buscar?termino=$_busquedaActual&esAdmin=true');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> jsonProductos = json.decode(response.body);
        List<Producto> resultadosBusqueda = [];

        for (var json in jsonProductos) {
          resultadosBusqueda.add(
            Producto(
              codigo: json['codigo'] ?? '',
              nombre: json['nombre'] ?? 'Sin nombre',
              precio: (json['precio'] ?? 0.0).toDouble(),
              familia: json['familia'] ?? 'VARIOS',
              activo: json['activo'] ?? true, // Sincronizado
            ),
          );
        }

        listaProductos.value = resultadosBusqueda;
      }
    } catch (e) {
      print("Error en el buscador asincrónico del admin: $e");
      // Fallback local por si falla la red en caliente
      _aplicarFiltros();
    }
  }

  // Aplicar filtros de búsqueda locales manteniendo la persistencia en memoria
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

  // 🚀 ARCHIVO: productos_controller.dart (Baja Lógica Sincronizada)
  Future<void> cambiarEstadoProducto(dynamic codigo) async {
    try {
      // Pegamos directo a la ruta estructurada PUT que configuramos en tu Java
      final url = Uri.parse('https://forrajeria-anton-backend.onrender.com/api/productos/${codigo.toString().trim()}/cambiar-estado');

      final response = await http.put(
        url,
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode != 200) {
        throw Exception("El servidor respondió con código: ${response.statusCode}");
      }
    } catch (e) {
      print("Error en cambiarEstadoProducto: $e");
      rethrow;
    }
  }

  // 🚀 ENVIAR .DBF: Envía la ráfaga de bytes directo al Backend en Render
  Future<void> procesarArchivoDbf(Uint8List fileBytes, String fileName) async {
    print("Iniciando despacho de bytes hacia el servidor de Render...");
    final url = Uri.parse('https://forrajeria-anton-backend.onrender.com/api/productos/importar');

    try {
      var request = http.MultipartRequest('POST', url);
      var multipartFile = http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
      );

      request.files.add(multipartFile);
      var response = await request.send();

      if (response.statusCode == 200) {
        print("¡Sincronización remota completada con éxito en PostgreSQL!");
        // Al finalizar con éxito, forzamos la actualización visual del admin
        await inicializar();
      } else {
        print("Error en el servidor de Render. Código recibido: ${response.statusCode}");
      }
    } catch (e) {
      print("Error crítico de red al intentar conectar Flutter con tu Backend: $e");
    }
  }
}