import 'dart:typed_data';
import '../models/producto.dart';

class DbfParser {
  // Función principal: Recibe los bytes puros del archivo .dbf y devuelve la lista de productos
  static List<Producto> parsearBytes(Uint8List bytes) {
    List<Producto> productosCargados = [];

    if (bytes.length < 32) {
      print("Error: El archivo es demasiado chico para ser un DBF válido.");
      return productosCargados;
    }

    // 1. LEER CABECERA (Header)
    // El byte 1, 2 y 3 nos dicen la fecha de modificación.
    // Los bytes 4 al 7 (32-bit entero) nos dicen la cantidad total de registros en la tabla.
    int cantidadRegistros = bytes.buffer.asByteData().getUint32(4, Endian.little);

    // Los bytes 8 y 9 indican dónde termina la cabecera y empiezan los datos reales
    int inicioDatos = bytes.buffer.asByteData().getUint16(8, Endian.little);

    // Los bytes 10 y 11 indican el tamaño exacto de cada fila (registro)
    int tamanoRegistro = bytes.buffer.asByteData().getUint16(10, Endian.little);

    print("Detectados: $cantidadRegistros registros. Inicio de datos en byte: $inicioDatos");

    // 2. LEER REGISTROS
    // Nos paramos donde empiezan los datos y vamos saltando de a 'tamanoRegistro' bytes
    int posicionActual = inicioDatos;

    for (int i = 0; i < cantidadRegistros; i++) {
      if (posicionActual + tamanoRegistro > bytes.length) break;

      // El primer byte de cada registro indica si está borrado (0x2A es '*', 0x20 es espacio/activo)
      int estadoBorrado = bytes[posicionActual];

      if (estadoBorrado == 0x20) { // Si el registro está válido en tu sistema local

        // Supongamos que tu estructura de Forrajería Anton exporta así:
        // Código: primeros 10 bytes del registro
        // Nombre: siguientes 30 bytes
        // Precio: siguientes 10 bytes
        // Familia/Rubro: siguientes 15 bytes

        // Convertimos esos fragmentos de bytes a texto limpio (rebanando el array)
        String codigo = _bytesAString(bytes.sublist(posicionActual + 1, posicionActual + 11));
        String nombre = _bytesAString(bytes.sublist(posicionActual + 11, posicionActual + 41));
        String precioTexto = _bytesAString(bytes.sublist(posicionActual + 41, posicionActual + 51));
        String familia = _bytesAString(bytes.sublist(posicionActual + 51, posicionActual + 66));

        // Limpiamos espacios y parseamos el precio
        double precio = double.tryParse(precioTexto.trim()) ?? 0.0;

        if (codigo.isNotEmpty && nombre.isNotEmpty) {
          productosCargados.add(
            Producto(
              codigo: codigo.trim(),
              nombre: nombre.trim(),
              precio: precio,
              familia: familia.isEmpty ? 'General' : familia.trim(),
            ),
          );
        }
      }

      posicionActual += tamanoRegistro; // Saltamos al siguiente artículo
    }

    return productosCargados;
  }

  // Método auxiliar para transformar bytes binarios a caracteres legibles (ASCII/ISO)
  static String _bytesAString(Uint8List fragmento) {
    return String.fromCharCodes(fragmento.where((b) => b >= 32 && b <= 126));
  }
}