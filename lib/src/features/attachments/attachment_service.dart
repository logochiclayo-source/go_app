import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:sqflite/sqflite.dart';

import '../../data/db.dart';
import '../../data/models.dart';

class AttachmentService {
  final _picker = ImagePicker();

  Future<Database> get _db async => await GoDb.instance();

  // ---- Rutas privadas
  Future<Directory> _taskDir(int tareaId) async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'attachments', 'tarea_$tareaId'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  // ---- Listar
  Future<List<Adjunto>> listarPorTarea(int tareaId) async {
    final db = await _db;
    final rows = await db.query('adjuntos',
        where: 'tarea_id=?', whereArgs: [tareaId], orderBy: 'id DESC');
    return rows.map((m) => Adjunto(
      id: m['id'] as int,
      tareaId: m['tarea_id'] as int,
      uri: m['uri'] as String,
      mime: m['mime'] as String?,
      bytes: m['bytes'] as int?,
    )).toList();
  }

  // ---- Eliminar
  Future<void> eliminarAdjunto(int adjuntoId) async {
    final db = await _db;
    final rows = await db.query('adjuntos', where: 'id=?', whereArgs: [adjuntoId], limit: 1);
    if (rows.isEmpty) return;
    final path = rows.first['uri'] as String;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    await db.delete('adjuntos', where: 'id=?', whereArgs: [adjuntoId]);
  }

  // ---- Imagen desde cámara
  Future<Adjunto?> agregarDesdeCamara(int tareaId) async {
    final x = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1280);
    if (x == null) return null;
    return _procesarImagen(tareaId, x);
  }

  // ---- Imagen desde galería
  Future<Adjunto?> agregarDesdeGaleria(int tareaId) async {
    final x = await _picker.pickImage(source: ImageSource.gallery);
    if (x == null) return null;
    return _procesarImagen(tareaId, x);
  }

  // ---- Documento (PDF/DOCX/XLSX/PNG/JPG)
  Future<Adjunto?> agregarDesdeDocumento(int tareaId) async {
    final res = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      withData: false,
      type: FileType.custom,
      allowedExtensions: ['pdf','doc','docx','xls','xlsx','png','jpg','jpeg','webp'],
    );
    if (res == null || res.files.isEmpty) return null;

    final file = res.files.first;
    final srcPath = file.path;
    if (srcPath == null) return null;

    final dir = await _taskDir(tareaId);
    final dstName = _uniqueName(dir, p.basename(srcPath));
    final dstPath = p.join(dir.path, dstName);

    // Copia “tal cual”
    final src = File(srcPath);
    final copied = await src.copy(dstPath);

    final mime = _guessMimeByExt(dstName);
    final bytes = await copied.length();

    final db = await _db;
    final id = await db.insert('adjuntos', {
      'tarea_id': tareaId,
      'uri': copied.path,
      'mime': mime,
      'bytes': bytes,
    });

    return Adjunto(id: id, tareaId: tareaId, uri: copied.path, mime: mime, bytes: bytes);
  }

  // ---- Imagen: compresión y guardado
  Future<Adjunto?> _procesarImagen(int tareaId, XFile x) async {
    try {
      final dir = await _taskDir(tareaId);

      // Nombre destino .jpg (comprimido)
      final baseName = p.basenameWithoutExtension(x.path).replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
      final dstName = _uniqueName(dir, '$baseName.jpg');
      final dstPath = p.join(dir.path, dstName);

      // Lee bytes y comprime a ~85% calidad, lado largo 1280
      final srcBytes = await x.readAsBytes();
      final compressed = await FlutterImageCompress.compressWithList(
        srcBytes,
        quality: 85,
        format: CompressFormat.jpeg,
        keepExif: true,
        minWidth: 720,   // si es horizontal, asegura mínimo
        minHeight: 720,  // si es vertical, asegura mínimo
      );

      final f = File(dstPath);
      await f.writeAsBytes(compressed, flush: true);
      final bytes = await f.length();

      final db = await _db;
      final id = await db.insert('adjuntos', {
        'tarea_id': tareaId,
        'uri': f.path,
        'mime': 'image/jpeg',
        'bytes': bytes,
      });

      return Adjunto(id: id, tareaId: tareaId, uri: f.path, mime: 'image/jpeg', bytes: bytes);
    } catch (e) {
      if (kDebugMode) print('Error procesando imagen: $e');
      return null;
    }
  }

  // ---- Utilidades
  String _uniqueName(Directory dir, String desired) {
    var name = desired;
    var i = 1;
    final b = p.basenameWithoutExtension(desired);
    final ext = p.extension(desired);
    while (File(p.join(dir.path, name)).existsSync()) {
      name = '${b}_$i$ext';
      i++;
    }
    return name;
  }

  String? _guessMimeByExt(String filename) {
    final ext = p.extension(filename).toLowerCase();
    switch (ext) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.pdf':
        return 'application/pdf';
      case '.doc':
        return 'application/msword';
      case '.docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case '.xls':
        return 'application/vnd.ms-excel';
      case '.xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    }
    return null;
  }
}