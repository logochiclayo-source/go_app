import 'dart:io';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../../shared/utils.dart';
import '../tasks/task_service.dart';
import 'whatsapp_template.dart';

class WaService {
  /// Genera el texto para un responsable usando la plantilla persistida.
  static Future<String> generarTextoResponsable(int responsableId, TaskService svc) async {
    final tpl = await WhatsAppTemplateManager.load();
    return tpl.buildForResponsable(responsableId: responsableId, svc: svc);
  }

  /// Envío **solo texto** a WhatsApp (nativo).
  static Future<void> enviarTexto(String telefonoE164, String texto) async {
    final tel = normalizaTelefonoPeru(telefonoE164);
    final uriWa = Uri.parse('whatsapp://send?phone=$tel&text=${Uri.encodeComponent(texto)}');

    // Intenta abrir la app nativa
    if (await canLaunchUrl(uriWa)) {
      await launchUrl(uriWa, mode: LaunchMode.externalApplication);
      return;
    }

    // Fallback web (abre la app en Android si está instalada)
    final uriWeb = Uri.parse('https://wa.me/$tel?text=${Uri.encodeComponent(texto)}');
    await launchUrl(uriWeb, mode: LaunchMode.externalApplication);
  }

  /// Envío con **adjuntos** (texto + archivos).
  /// Nota: para adjuntar a un número específico, WhatsApp exige que esté en la agenda;
  /// por compatibilidad, usamos la hoja de compartir: el usuario elige el chat.
  static Future<void> compartirConAdjuntos({
    required String texto,
    required List<File> archivos,
  }) async {
    final xfiles = archivos.map((f) => XFile(f.path)).toList();
    await Share.shareXFiles(
      xfiles,
      text: texto,
      subject: 'GO — Pendientes',
    );
  }
}