import 'package:flutter/material.dart';

/// Colores corporativos
class GoColors {
  static const primary = Color(0xFF0B3D91); // azul petróleo
  static const ok = Color(0xFF2E7D32);      // verde estados OK
  static const alert = Color(0xFFC62828);   // rojo alerta
  static const textDark = Color(0xFF2E2E2E);
}

/// Defaults de negocio (editables luego en Ajustes)
class GoDefaults {
  // Importancia (pesos para productividad)
  static const pesoAlta = 1.0;
  static const pesoMedia = 0.7;
  static const pesoBaja = 0.4;

  // Alertas: horas por defecto (HH:mm)
  static const horaPlazo = '09:00';
  static const horaAlta = '08:30';
  static const horaSeguimiento = '09:30';

  // WhatsApp / Mensajería
  static const incluirEtiquetaAlta = false;
  static const incluirPorcentajeAvance = false;
  static const incluirUltimoComentario = false;

  // Compartir (canales)
  static const compartirWhatsapp = true;
  static const compartirCorreo = false;
  static const compartirTeams = false;

  // Modo ahorro (interruptor + flags)
  static const modoAhorro = false;
  static const ahorroReducirAnimaciones = true;
  static const ahorroLimitarPrecargas = true;
  static const ahorroDesactivarEfectos = true;
  static const ahorroLimitarRefrescos = true;
  static const ahorroPausarSeguimientoNoCritico = false;
}