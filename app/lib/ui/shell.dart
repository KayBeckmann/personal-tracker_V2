import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/dienste/erinnerungen.dart';
import '../core/sitzung.dart';
import '../core/sync/sync_dienst.dart';
import 'aufgaben/aufgaben.dart';
import 'einkauf/einkauf.dart';
import 'einstellungen/einstellungen.dart';
import 'finanzen/haushaltsbuch.dart';
import 'navigation.dart';
import 'notizen/notizen.dart';
import 'termine/termine.dart';
import 'raeume/freigaben.dart';
import 'thema.dart';
import 'sync/sync.dart';
import 'uebersicht/uebersicht.dart';
import 'zugang/rahmen.dart';

/// Rahmen nach Mock-up 01: breite Ansicht mit Seitenleiste in einer
/// abgerundeten Fläche. Schmal: schlanke Kopfzeile, unten eine Leiste mit
/// Übersicht, bis zu drei Modulen und „Mehr“ für den Rest.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  static const breitAb = 820.0;

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  StreamSubscription<String>? _webHinweise;

  @override
  void initState() {
    super.initState();
    final e = ref.read(erinnerungenProvider);
    if (e is WebErinnerungen) {
      _webHinweise = e.hinweise.listen((t) {
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
            content: Text('Erinnerung: $t'),
            duration: const Duration(seconds: 12),
          ));
        }
      });
    }
  }

  @override
  void dispose() {
    _webHinweise?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sichtbar = _bereiche(ref);
    // Ein abgeschaltetes Modul (auch von einem anderen Gerät) führt zur Übersicht.
    final gewaehlt = ref.watch(bereichProvider);
    final bereich = sichtbar.contains(gewaehlt) ? gewaehlt : Bereich.uebersicht;
    final f = context.farben;
    final inhalt = switch (bereich) {
      Bereich.uebersicht => const UebersichtSeite(),
      Bereich.termine => const TermineSeite(),
      Bereich.aufgaben => const AufgabenSeite(),
      Bereich.notizen => const NotizenSeite(),
      Bereich.finanzen => const HaushaltsbuchSeite(),
      Bereich.einkauf => const EinkaufSeite(),
      Bereich.freigaben => const FreigabenSeite(),
      Bereich.einstellungen => const EinstellungenSeite(),
    };

    return LayoutBuilder(builder: (context, c) {
      final breit = c.maxWidth >= Shell.breitAb;
      if (!breit) {
        final leiste = schmaleLeiste(sichtbar);
        return Scaffold(
          backgroundColor: f.flaeche,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _SchmaleKopfzeile(bereich: bereich),
                Expanded(
                  child: SingleChildScrollView(
                    key: PageStorageKey('inhalt-${bereich.name}'),
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                    child: inhalt,
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _UntereLeiste(aktiv: bereich, leiste: leiste.leiste, mehr: leiste.mehr),
        );
      }
      return Scaffold(
        backgroundColor: f.hintergrund,
        body: SafeArea(
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1180),
              margin: EdgeInsets.symmetric(vertical: c.maxHeight > 700 ? 28 : 12, horizontal: 20),
              decoration: BoxDecoration(
                color: f.flaeche,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [BoxShadow(color: f.schatten, blurRadius: 70, offset: const Offset(0, 24))],
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Seitenleiste(aktiv: bereich),
                  Expanded(
                    child: SingleChildScrollView(
                      key: PageStorageKey('inhalt-${bereich.name}'),
                      padding: const EdgeInsets.fromLTRB(52, 36, 52, 45),
                      child: inhalt,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

String _markenUnter(WidgetRef ref) => ref.watch(syncProvider).verbunden ? 'V2 · SYNC' : 'V2 · LOKAL';

List<Bereich> _bereiche(WidgetRef ref) => sichtbareBereiche(
      aus: ref.watch(bestandProvider.select((b) => b.einstellungen.ausgeblendet)),
      freigaben: ref.watch(syncProvider).verbunden || ref.watch(bestandProvider).raeume.isNotEmpty,
    );

/// Aufteilung für schmale Bildschirme: Übersicht und die ersten drei
/// Module unten, alles Übrige (weitere Module, Freigaben, Einstellungen)
/// hinter „Mehr“.
({List<Bereich> leiste, List<Bereich> mehr}) schmaleLeiste(List<Bereich> sichtbar) {
  final module = sichtbar.where((b) => b.modul).toList();
  final leiste = [Bereich.uebersicht, ...module.take(3)];
  return (leiste: leiste, mehr: [for (final b in sichtbar) if (!leiste.contains(b)) b]);
}

class _Seitenleiste extends ConsumerWidget {
  const _Seitenleiste({required this.aktiv});
  final Bereich aktiv;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = context.farben;
    return Container(
      width: 224,
      decoration: BoxDecoration(color: f.seite, border: Border(right: BorderSide(color: f.seiteRand))),
      padding: const EdgeInsets.fromLTRB(20, 34, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(10, 0, 10, 30), child: Markenzeichen(unter: _markenUnter(ref))),
          // Scrollbar, damit niedrige Fenster nicht überlaufen.
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final b in _bereiche(ref))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _NavKnopf(bereich: b, aktiv: b == aktiv),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: SyncStatusText(style: TextStyle(fontSize: 12, color: f.leise, height: 1.5)),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('sperren'),
              onPressed: () => ref.read(sitzungProvider.notifier).sperren(),
              icon: const Icon(Icons.lock_outline, size: 18),
              label: const Text('Sperren'),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavKnopf extends ConsumerWidget {
  const _NavKnopf({required this.bereich, required this.aktiv});
  final Bereich bereich;
  final bool aktiv;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = context.farben;
    return Material(
      color: aktiv ? f.navAktiv : Colors.transparent,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        key: Key('nav-${bereich.name}'),
        borderRadius: BorderRadius.circular(13),
        onTap: () => ref.read(bereichProvider.notifier).gehe(bereich),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(bereich.icon, size: 17, color: aktiv ? f.navAktivText : f.gedaempft),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  bereich.titel,
                  style: TextStyle(color: aktiv ? f.navAktivText : f.gedaempft, fontWeight: aktiv ? FontWeight.w600 : FontWeight.w400),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SchmaleKopfzeile extends ConsumerWidget {
  const _SchmaleKopfzeile({required this.bereich});
  final Bereich bereich;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = context.farben;
    return Container(
      decoration: BoxDecoration(color: f.seite, border: Border(bottom: BorderSide(color: f.seiteRand))),
      padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
      child: Row(
        children: [
          Icon(bereich.icon, size: 20, color: f.navAktivText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(bereich.kurz, key: const Key('kopf-titel'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: f.text), overflow: TextOverflow.ellipsis),
                Text(_markenUnter(ref), style: TextStyle(fontSize: 10, letterSpacing: 1.2, color: f.leise)),
              ],
            ),
          ),
          IconButton(
            key: const Key('sperren'),
            tooltip: 'Sperren',
            onPressed: () => ref.read(sitzungProvider.notifier).sperren(),
            icon: Icon(Icons.lock_outline, color: f.gedaempft),
          ),
        ],
      ),
    );
  }
}

class _UntereLeiste extends ConsumerWidget {
  const _UntereLeiste({required this.aktiv, required this.leiste, required this.mehr});
  final Bereich aktiv;
  final List<Bereich> leiste;
  final List<Bereich> mehr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = context.farben;
    final index = leiste.indexOf(aktiv);
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        backgroundColor: f.seite,
        indicatorColor: f.navAktiv,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontSize: 11.5,
              color: s.contains(WidgetState.selected) ? f.navAktivText : f.gedaempft,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
            )),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(size: 22, color: s.contains(WidgetState.selected) ? f.navAktivText : f.gedaempft)),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: f.seiteRand))),
        child: NavigationBar(
          selectedIndex: index >= 0 ? index : leiste.length,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (i) {
            if (i < leiste.length) {
              ref.read(bereichProvider.notifier).gehe(leiste[i]);
            } else {
              _mehrZeigen(context, ref);
            }
          },
          destinations: [
            for (final b in leiste) NavigationDestination(key: Key('nav-${b.name}'), icon: Icon(b.icon), label: b.kurz),
            const NavigationDestination(key: Key('nav-mehr'), icon: Icon(Icons.more_horiz), label: 'Mehr'),
          ],
        ),
      ),
    );
  }

  Future<void> _mehrZeigen(BuildContext context, WidgetRef ref) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (ctx) {
          final f = ctx.farben;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final b in mehr)
                    ListTile(
                      key: Key('nav-${b.name}'),
                      leading: Icon(b.icon, color: b == aktiv ? f.navAktivText : f.gedaempft),
                      title: Text(b.titel, style: TextStyle(fontWeight: b == aktiv ? FontWeight.w600 : FontWeight.w400)),
                      selected: b == aktiv,
                      selectedTileColor: f.navAktiv,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      onTap: () {
                        Navigator.pop(ctx);
                        ref.read(bereichProvider.notifier).gehe(b);
                      },
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: SyncStatusText(style: TextStyle(fontSize: 12, color: f.leise, height: 1.5)),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
