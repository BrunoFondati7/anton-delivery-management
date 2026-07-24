import 'package:flutter/material.dart';
import '../../shared/models/producto.dart';

// Estructura para representar un ítem dentro del carrito (Producto + Cantidad)
class ItemCarrito {
  final Producto producto;
  int cantidad;

  ItemCarrito({required this.producto, this.cantidad = 1});
}

class CarritoController {
  // Patrón Singleton para acceder al mismo carrito desde cualquier pantalla
  static final CarritoController _instancia = CarritoController._interno();
  factory CarritoController() => _instancia;
  CarritoController._interno();

  // El ValueNotifier avisa a la interfaz automáticamente cuando el carrito cambia
  final ValueNotifier<List<ItemCarrito>> items = ValueNotifier([]);

  // Agregar producto o sumar cantidad
  void agregarProducto(Producto producto) {
    final listaActual = List<ItemCarrito>.from(items.value);

    // Buscamos si el producto ya estaba en el carrito
    final index = listaActual.indexWhere((item) => item.producto.codigo == producto.codigo);

    if (index >= 0) {
      listaActual[index].cantidad++;
    } else {
      listaActual.add(ItemCarrito(producto: producto));
    }

    items.value = listaActual; // Notifica el cambio
  }

  // Restar cantidad o eliminar si llega a 0
  void removerProducto(Producto producto) {
    final listaActual = List<ItemCarrito>.from(items.value);
    final index = listaActual.indexWhere((item) => item.producto.codigo == producto.codigo);

    if (index >= 0) {
      if (listaActual[index].cantidad > 1) {
        listaActual[index].cantidad--;
      } else {
        listaActual.removeAt(index);
      }
      items.value = listaActual;
    }
  }

  // Vaciar carrito - Limpia la lista reactiva
  void limpiarCarrito() {
    items.value = [];
  }

  // Calcular el precio total de la compra
  double get total {
    return items.value.fold(0, (suma, item) => suma + (item.producto.precio * item.cantidad));
  }

  // =========================================================================
  // 🚚 SECCIÓN RECONFIGURADA: REGLAS DE NEGOCIO PARA ENVÍOS (BLOQUE 4)
  // =========================================================================

  // 1. Define el mínimo de compra estricto según la localidad seleccionada por el usuario
  double obtenerMinimoEnvio(String localidad) {
    switch (localidad.trim().toUpperCase()) {
      case "BECCAR":
      case "SAN ISIDRO":
        return 25000.0; // Mínimo base local
      case "MARTÍNEZ":
      case "MARTINEZ":
      case "ACASSUSO":
        return 30000.0; // Franja intermedia
      default:
        return 35000.0; // Zonas del partido más alejadas o periféricas
    }
  }

  // 2. Valida de forma reactiva si el total del carrito cubre el mínimo de la zona
  bool cumpleConMinimo(String localidad) {
    return total >= obtenerMinimoEnvio(localidad);
  }

  // 3. Alerta Horaria Crystal: Devuelve true si la entrega requiere el cartel naranja informativo
  // Específico para Acassuso y Martínez debido a restricciones logísticas de franja horaria
  bool requiereAlertaHoraria(String localidad) {
    String loc = localidad.trim().toUpperCase();
    return loc == "MARTÍNEZ" || loc == "MARTINEZ" || loc == "ACASSUSO";
  }
}