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

  // Vaciar carrito - Tu método nativo que limpia la lista reactiva
  void limpiarCarrito() {
    items.value = [];
  }

  // Calcular el precio total
  double get total {
    return items.value.fold(0, (suma, item) => suma + (item.producto.precio * item.cantidad));
  }
}