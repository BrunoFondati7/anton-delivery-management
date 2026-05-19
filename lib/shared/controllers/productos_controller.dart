import 'package:flutter/material.dart';
import '../models/producto.dart';
import 'dart:typed_data';
import '../utils/dbf_parser.dart';

class ProductosController {
  static final ProductosController _instancia = ProductosController._interno();

  factory ProductosController() => _instancia;

  ProductosController._interno();

  // Lista maestra original (Suele venir de la base de datos)
  final List<Producto> _todosLosProductos = [
    Producto(codigo: 'ALIM001',
        nombre: 'Alimento Perro Adulto 10kg',
        precio: 15000,
        familia: 'Alimento'),
    Producto(codigo: 'ALIM002',
        nombre: 'Alimento Gato Cachorro 3kg',
        precio: 8500,
        familia: 'Alimento'),
    Producto(codigo: 'LIMP001',
        nombre: 'Detergente Concentrado 1L',
        precio: 2300,
        familia: 'Limpieza'),
    Producto(codigo: 'LIMP002',
        nombre: 'Desinfectante de Pisos 5L',
        precio: 4100,
        familia: 'Limpieza'),
    Producto(codigo: 'HOGA001',
        nombre: 'Bolsa de Carbón Vegetal 4kg',
        precio: 1800,
        familia: 'Hogar'),
  ];

  // Esta es la lista reactiva que la interfaz va a escuchar (comienza con todos)
  final ValueNotifier<List<Producto>> listaProductos = ValueNotifier([]);

  // Guardamos el texto de búsqueda actual
  String _busquedaActual = "";

  // Inicializamos la lista expuesta
  void inicializar() {
    listaProductos.value = List.from(_todosLosProductos);
  }

  // Filtrar productos según el buscador
  void filtrarProductos(String consulta) {
    _busquedaActual = consulta.toLowerCase();
    _aplicarFiltros();
  }

  // Aplicar filtros de búsqueda manteniendo los cambios de estado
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

  // El interruptor de Baja Lógica
  void cambiarEstadoProducto(String codigo) {
    // Cambiamos el estado en la lista maestra global
    final indexMaestro = _todosLosProductos.indexWhere((p) =>
    p.codigo == codigo);
    if (indexMaestro >= 0) {
      _todosLosProductos[indexMaestro].activo =
      !_todosLosProductos[indexMaestro].activo;
    }
    // Refrescamos la lista visible con el filtro que esté puesto
    _aplicarFiltros();
  }

// Recibe los bytes puros desde la pantalla del admin y procesa la actualización
  void procesarArchivoDbf(Uint8List bytes) {
    print("Iniciando decodificación binaria del DBF...");

    // Ejecutamos el parser que creamos recién
    List<Producto> nuevosProductos = DbfParser.parsearBytes(bytes);

    if (nuevosProductos.isNotEmpty) {
      // Reemplazamos la lista maestra con la información fresca del archivo local
      _todosLosProductos.clear();
      _todosLosProductos.addAll(nuevosProductos);

      // Notificamos el cambio para actualizar la interfaz del admin y del cliente
      _aplicarFiltros();
      print("¡Catálogo actualizado con éxito!");
    }
  }
}