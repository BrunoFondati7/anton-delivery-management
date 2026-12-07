import 'dart:ui';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/controllers/productos_controller.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> with TickerProviderStateMixin {
  final productosCtrl = ProductosController();
  final _buscadorController = TextEditingController();

  String _nombreArchivoSeleccionado = "Ningún archivo seleccionado";
  Uint8List? _archivoBytes;
  bool _subiendoDbf = false;

  String _nombreZipSeleccionado = "Ningún paquete de fotos seleccionado";
  Uint8List? _zipBytes;
  bool _subiendoZip = false;

  List<dynamic> _maestroProductos = [];
  List<dynamic> _productosFiltrados = [];
  bool _cargando = true;

  // Caché de futuros por código para no disparar peticiones duplicadas al scrollear
  final Map<String, Future<String?>> _futurosFotos = {};

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _cargarDatosIniciales();

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    _buscadorController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatosIniciales() async {
    await productosCtrl.inicializar();
    if (!mounted) return;
    setState(() {
      _maestroProductos = List.from(productosCtrl.listaProductos.value);
      _productosFiltrados = List.from(productosCtrl.listaProductos.value);
      _cargando = false;
    });
  }

  Future<void> _recargarCatalogoAdmin() async {
    await productosCtrl.inicializar();
    _futurosFotos.clear();
    if (!mounted) return;
    setState(() {
      _maestroProductos = List.from(productosCtrl.listaProductos.value);
      _filtrarProductosLocal(_buscadorController.text);
    });
  }

  void _filtrarProductosLocal(String query) {
    if (query.isEmpty) {
      setState(() {
        _productosFiltrados = List.from(_maestroProductos);
      });
      return;
    }

    final resultados = _maestroProductos.where((p) {
      final nombre = p.nombre.toString().toLowerCase();
      final codigo = p.codigo.toString().toLowerCase();
      final termino = query.toLowerCase();
      return nombre.contains(termino) || codigo.contains(termino);
    }).toList();

    setState(() {
      _productosFiltrados = resultados;
    });
  }

  Future<String?> _futureFotoProducto(String codigoLimpio) {
    return _futurosFotos.putIfAbsent(codigoLimpio, () async {
      try {
        final url = Uri.parse(
          'https://forrajeria-anton-backend.onrender.com/api/productos/$codigoLimpio/foto',
        );
        final res = await http.get(url);
        if (res.statusCode == 200 && res.body.isNotEmpty) {
          final limpio = res.body.replaceAll('"', '').trim();
          return limpio.isNotEmpty ? limpio : null;
        }
      } catch (e) {
        debugPrint("Error levantando foto en admin: $e");
      }
      return null;
    });
  }

  Future<void> _seleccionarArchivoDBF() async {
    final FilePickerResult? result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['dbf'],
      withData: true,
    );

    if (result != null && mounted) {
      setState(() {
        _nombreArchivoSeleccionado = result.files.single.name;
        _archivoBytes = result.files.single.bytes;
      });
    }
  }

  Future<void> _subirArchivoDbfAlServidor() async {
    if (_archivoBytes == null) return;

    setState(() => _subiendoDbf = true);
    try {
      await productosCtrl.procesarArchivoDbf(_archivoBytes!, _nombreArchivoSeleccionado);
      await _recargarCatalogoAdmin();
      if (!mounted) return;
      setState(() {
        _archivoBytes = null;
        _nombreArchivoSeleccionado = "Ningún archivo seleccionado";
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Catálogo .DBF procesado y actualizado con éxito!'),
          backgroundColor: Color(0xff008f7a),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al procesar el archivo .DBF: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _subiendoDbf = false);
      }
    }
  }

  Future<void> _seleccionarArchivoZIP() async {
    final FilePickerResult? result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
      withData: true,
    );

    if (result != null && mounted) {
      setState(() {
        _nombreZipSeleccionado = result.files.single.name;
        _zipBytes = result.files.single.bytes;
      });
    }
  }

  Future<void> _subirZipFotosToServer() async {
    if (_zipBytes == null) return;

    setState(() => _subiendoZip = true);
    final url = Uri.parse(
      'https://forrajeria-anton-backend.onrender.com/api/productos/importar-fotos-zip',
    );

    try {
      final request = http.MultipartRequest('POST', url);
      final multipartFile = http.MultipartFile.fromBytes(
        'file',
        _zipBytes!,
        filename: _nombreZipSeleccionado,
      );

      request.files.add(multipartFile);
      final response = await request.send();

      if (response.statusCode == 200) {
        await _recargarCatalogoAdmin();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Paquete .ZIP procesado con éxito! Fotos vinculadas en Postgres. 🎉'),
            backgroundColor: Color(0xff008f7a),
          ),
        );
        setState(() {
          _zipBytes = null;
          _nombreZipSeleccionado = "Ningún paquete de fotos seleccionado";
        });
      } else {
        throw Exception("Código de error de servidor: ${response.statusCode}");
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al subir el lote de fotos: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _subiendoZip = false);
      }
    }
  }

  Future<void> _subirFotoUnitariaAdmin(String codigoProducto) async {
    try {
      final FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.image,
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final bytesImagen = file.bytes;

        if (bytesImagen == null) return;

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Actualizando foto del artículo... ⏳')),
        );

        final url = Uri.parse(
          'https://forrajeria-anton-backend.onrender.com/api/productos/${codigoProducto.trim()}/vincular-foto',
        );

        final request = http.MultipartRequest('POST', url);
        request.files.add(
          http.MultipartFile.fromBytes(
            'foto',
            bytesImagen,
            filename: file.name,
          ),
        );

        final streamedResponse = await request.send();
        final response = await http.Response.fromStream(streamedResponse);

        if (response.statusCode == 200) {
          imageCache.clear();
          imageCache.clearLiveImages();

          await _recargarCatalogoAdmin();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('📸 ¡Imagen vinculada correctamente de forma unitaria!'),
              backgroundColor: Color(0xff008f7a),
            ),
          );
        } else {
          throw Exception("Falla en Servidor: ${response.statusCode} - ${response.body}");
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al vincular foto individual: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _volverAlCatalogo() async {
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/catalogo');
  }

  Future<void> _cerrarSesionAdmin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('email');
    await prefs.remove('user_email');
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/auth');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF02040A),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.storefront_rounded, color: Colors.white.withOpacity(0.8), size: 22),
          tooltip: "Volver al menú de compra",
          onPressed: _volverAlCatalogo,
        ),
        title: const Text(
          "Panel de Control Interno",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(color: Colors.transparent),
          ),
        ),
        shape: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05), width: 1)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 24),
            onPressed: _recargarCatalogoAdmin,
            tooltip: "Refrescar datos del servidor",
          ),
          IconButton(
            icon: Icon(Icons.logout_rounded, color: Colors.white.withOpacity(0.7), size: 22),
            tooltip: "Cerrar Sesión de Admin",
            onPressed: _cerrarSesionAdmin,
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Stack(
        children: [
          // 🪐 FIX GLOW 1: Orbe Cian Superior Izquierdo MAXIMIZADO (Ampliado a 650px)
          Positioned(
            top: -200,
            left: -200,
            child: ScaleTransition(
              scale: _glowAnimation,
              child: Container(
                width: 650,
                height: 650,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF00D2FF).withOpacity(0.24),
                      const Color(0xFF00D2FF).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 🪐 FIX GLOW 2: Orbe Azul Eléctrico Central Derecho MAXIMIZADO (Ampliado a 700px)
          Positioned(
            top: MediaQuery.of(context).size.height * 0.2,
            right: -250,
            child: ScaleTransition(
              scale: _glowAnimation,
              child: Container(
                width: 700,
                height: 700,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF2F80ED).withOpacity(0.25),
                      const Color(0xFF2F80ED).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 🪐 FIX GLOW 3: Orbe Violeta Inferior Izquierdo MAXIMIZADO (Ampliado a 600px)
          Positioned(
            bottom: -150,
            left: -150,
            child: ScaleTransition(
              scale: _glowAnimation,
              child: Container(
                width: 600,
                height: 600,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF7C3AED).withOpacity(0.18),
                      const Color(0xFF7C3AED).withOpacity(0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // CAPA DE CONTENIDO FLOTANTE TRASLÚCIDO
          SafeArea(
            child: _cargando
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF2F80ED)))
                : Column(
              children: [
                // 📂 CONTENEDOR MAESTRO DE IMPORTACIONES
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: _buildTarjetaCrystal(
                    radio: 22,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          // FILA DE IMPORTACIÓN DBF
                          Row(
                            children: [
                              const Icon(
                                Icons.analytics_outlined,
                                size: 28,
                                color: Color(0xFF00D2FF),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "Catálogo Local (.DBF)",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Colors.white,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _nombreArchivoSeleccionado,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _archivoBytes != null
                                            ? const Color(0xFF00D2FF)
                                            : Colors.white.withOpacity(0.4),
                                        fontWeight: _archivoBytes != null
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white.withOpacity(0.05),
                                  foregroundColor: Colors.white,
                                  side: BorderSide(color: Colors.white.withOpacity(0.1)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                onPressed: _seleccionarArchivoDBF,
                                child: const Text(
                                  "Buscar .dbf",
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          if (_archivoBytes != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12.0),
                              child: SizedBox(
                                width: double.infinity,
                                height: 40,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2F80ED),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 4,
                                    shadowColor: const Color(0xFF2F80ED).withOpacity(0.3),
                                  ),
                                  onPressed: _subiendoDbf ? null : _subirArchivoDbfAlServidor,
                                  icon: _subiendoDbf
                                      ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 1.5,
                                    ),
                                  )
                                      : const Icon(Icons.cloud_upload, size: 18),
                                  label: Text(
                                    _subiendoDbf
                                        ? "Procesando catálogo..."
                                        : "Subir y Procesar Catálogo",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Divider(
                              color: Colors.white.withOpacity(0.06),
                              height: 1,
                            ),
                          ),

                          // FILA DE IMPORTACIÓN ZIP
                          Row(
                            children: [
                              const Icon(
                                Icons.photo_library_outlined,
                                size: 28,
                                color: Color(0xFF7C3AED),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "Paquete de Imágenes (.ZIP)",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Colors.white,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _nombreZipSeleccionado,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _zipBytes != null
                                            ? const Color(0xFF7C3AED)
                                            : Colors.white.withOpacity(0.4),
                                        fontWeight: _zipBytes != null
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white.withOpacity(0.05),
                                  foregroundColor: Colors.white,
                                  side: BorderSide(color: Colors.white.withOpacity(0.1)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                onPressed: _seleccionarArchivoZIP,
                                child: const Text(
                                  "Buscar .zip",
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          if (_zipBytes != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12.0),
                              child: SizedBox(
                                width: double.infinity,
                                height: 40,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF7C3AED),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 4,
                                    shadowColor: const Color(0xFF7C3AED).withOpacity(0.3),
                                  ),
                                  onPressed: _subiendoZip ? null : _subirZipFotosToServer,
                                  icon: _subiendoZip
                                      ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 1.5,
                                    ),
                                  )
                                      : const Icon(
                                    Icons.drive_folder_upload_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _subiendoZip
                                        ? "Inyectando Multimedia..."
                                        : "Vincular Fotos Masivamente",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                // BARRA DE BUSQUEDA LIQUID GLASS
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  child: _buildTarjetaCrystal(
                    radio: 16,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: TextField(
                        controller: _buscadorController,
                        onChanged: (value) => _filtrarProductosLocal(value),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: "Buscar producto por nombre o código...",
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
                          prefixIcon: Icon(
                            Icons.search,
                            color: Colors.white.withOpacity(0.5),
                            size: 20,
                          ),
                          suffixIcon: _buscadorController.text.isNotEmpty
                              ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: Colors.white70,
                              size: 18,
                            ),
                            onPressed: () {
                              _buscadorController.clear();
                              _filtrarProductosLocal("");
                            },
                          )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // GRID/LISTADO COMPLETO CRISTALIZADO DE ALTO CONTRASTE
                Expanded(
                  child: _productosFiltrados.isEmpty
                      ? Center(
                    child: Text(
                      "No se encontraron productos.",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.4),
                        fontSize: 14,
                      ),
                    ),
                  )
                      : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    itemCount: _productosFiltrados.length,
                    itemBuilder: (context, index) {
                      final p = _productosFiltrados[index];
                      final String codigoLimpio = p.codigo.toString().trim();

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: _buildTarjetaCrystal(
                          radio: 16,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            leading: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.02),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.05),
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: FutureBuilder<String?>(
                                  future: _futureFotoProducto(codigoLimpio),
                                  builder: (context, snapshot) {
                                    if (snapshot.connectionState ==
                                        ConnectionState.waiting) {
                                      return const Center(
                                        child: SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 1.5,
                                            color: Color(0xFF00D2FF),
                                          ),
                                        ),
                                      );
                                    }

                                    if (snapshot.hasData &&
                                        snapshot.data != null &&
                                        snapshot.data!.isNotEmpty) {
                                      try {
                                        return Image.memory(
                                          base64Decode(snapshot.data!),
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) =>
                                              Icon(
                                                Icons.broken_image_rounded,
                                                size: 18,
                                                color: Colors.white.withOpacity(0.3),
                                              ),
                                        );
                                      } catch (e) {
                                        return Icon(
                                          Icons.broken_image_rounded,
                                          size: 18,
                                          color: Colors.white.withOpacity(0.3),
                                        );
                                      }
                                    }
                                    return Icon(
                                      Icons.shopping_bag_outlined,
                                      size: 18,
                                      color: Colors.white.withOpacity(0.3),
                                    );
                                  },
                                ),
                              ),
                            ),
                            title: Text(
                              p.nombre,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 2.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Cód: ${p.codigo} | \$${p.precio.toStringAsFixed(0)}",
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "Familia: ${p.familia}",
                                    style: TextStyle(
                                      color: p.activo
                                          ? const Color(0xFF00D2FF).withOpacity(0.7)
                                          : Colors.redAccent.withOpacity(0.8),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.add_photo_alternate_outlined,
                                    color: Color(0xFF00D2FF),
                                    size: 20,
                                  ),
                                  onPressed: () => _subirFotoUnitariaAdmin(p.codigo),
                                  tooltip: "Vincular/Cambiar Foto a mano",
                                ),
                                const SizedBox(width: 2),
                                Theme(
                                  data: Theme.of(context).copyWith(
                                    canvasColor: Colors.transparent,
                                  ),
                                  child: Transform.scale(
                                    scale: 0.85,
                                    child: Switch(
                                      value: p.activo,
                                      activeThumbColor: Colors.white,
                                      activeTrackColor: const Color(0xFF2F80ED),
                                      inactiveThumbColor:
                                      Colors.white.withOpacity(0.3),
                                      inactiveTrackColor:
                                      Colors.white.withOpacity(0.08),
                                      trackOutlineColor:
                                      WidgetStateProperty.resolveWith<Color?>(
                                            (Set<WidgetState> states) =>
                                        Colors.transparent,
                                      ),
                                      onChanged: (nuevoEstado) async {
                                        try {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                nuevoEstado
                                                    ? 'Activando artículo en base de datos... ⏳'
                                                    : 'Aplicando baja lógica en base de datos... ⏳',
                                              ),
                                              duration: const Duration(
                                                milliseconds: 600,
                                              ),
                                            ),
                                          );
                                          await productosCtrl
                                              .cambiarEstadoProducto(p.codigo);
                                          await _recargarCatalogoAdmin();
                                        } catch (e) {
                                          if (!mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Error al procesar la baja lógica: $e',
                                              ),
                                              backgroundColor: Colors.redAccent,
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTarjetaCrystal({required Widget child, double radio = 16}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.015),
            borderRadius: BorderRadius.circular(radio),
            border: Border.all(color: Colors.white.withOpacity(0.05), width: 1.0),
          ),
          child: child,
        ),
      ),
    );
  }
}