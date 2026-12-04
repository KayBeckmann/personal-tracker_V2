import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sitzung.dart';

enum Bereich {
  uebersicht('Übersicht', Icons.radio_button_checked),
  termine('Termine', Icons.calendar_today_outlined, modul: true),
  aufgaben('Aufgaben', Icons.task_alt, modul: true),
  notizen('Notizen', Icons.notes_outlined, modul: true),
  finanzen('Haushaltsbuch', Icons.account_balance_wallet_outlined, modul: true, kurzTitel: 'Haushalt'),
  einkauf('Einkauf', Icons.shopping_cart_outlined, modul: true),
  freigaben('Freigaben', Icons.group_outlined),
  einstellungen('Einstellungen', Icons.settings_outlined);

  const Bereich(this.titel, this.icon, {this.modul = false, this.kurzTitel});
  final String titel;
  final String? kurzTitel;

  /// Titel für die untere Leiste und die schmale Kopfzeile.
  String get kurz => kurzTitel ?? titel;
  final IconData icon;

  /// Module lassen sich in den Einstellungen abschalten.
  final bool modul;

  static List<Bereich> get module => [for (final b in values) if (b.modul) b];
}

class BereichNotifier extends Notifier<Bereich> {
  @override
  Bereich build() => Bereich.uebersicht;
  void gehe(Bereich b) => state = b;
}

final bereichProvider = NotifierProvider<BereichNotifier, Bereich>(BereichNotifier.new);

/// Bereiche in der Navigation: ohne abgeschaltete Module ([aus]);
/// Freigaben nur mit Sync oder vorhandenen Räumen.
List<Bereich> sichtbareBereiche({Set<String> aus = const {}, bool freigaben = false}) =>
    [for (final b in Bereich.values) if (!aus.contains(b.name) && (b != Bereich.freigaben || freigaben)) b];

/// Beim Start gelesenes Farbschema (liegt unverschlüsselt, damit schon
/// der Entsperrbildschirm passt).
final startFarbschemaProvider = Provider<ThemeMode>((ref) => ThemeMode.system);

class FarbschemaNotifier extends Notifier<ThemeMode> {
  static const meta = 'farbschema';

  @override
  ThemeMode build() => ref.read(startFarbschemaProvider);

  Future<void> setzen(ThemeMode m) async {
    state = m;
    await ref.read(ablageProvider).setzeMeta(meta, m.name);
  }
}

final farbschemaProvider = NotifierProvider<FarbschemaNotifier, ThemeMode>(FarbschemaNotifier.new);
