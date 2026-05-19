class Producto {
  final String codigo;      // Código del DBF (ej: "ALIM001")
  final String nombre;      // Descripción del artículo
  final double precio;      // Precio de venta
  final String familia;     // Rubro para poder filtrar las familias excluidas
  bool activo;              // El interruptor del Admin (Baja lógica)

  Producto({
    required this.codigo,
    required this.nombre,
    required this.precio,
    required this.familia,
    this.activo = true,     // Por defecto, todo lo que se sube está activo
  });

  // Convierte un registro de la Base de Datos (PostgreSQL/JSON) a un Objeto Producto
  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      codigo: json['codigo'],
      nombre: json['nombre'],
      precio: (json['precio'] as num).toDouble(),
      familia: json['familia'],
      activo: json['activo'] ?? true,
    );
  }

  // Convierte el Objeto Producto a JSON (Útil para mandarlo a la base de datos)
  Map<String, dynamic> toJson() {
    return {
      'codigo': codigo,
      'nombre': nombre,
      'precio': precio,
      'familia': familia,
      'activo': activo,
    };
  }
}