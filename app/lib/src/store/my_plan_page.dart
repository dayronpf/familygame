import 'package:flutter/material.dart';

import '../brand.dart';
import '../ui/night_background.dart';
import '../ui/palette.dart';
import 'access.dart';
import 'paywall_page.dart';
import 'purchases.dart';

/// «Mi plan»: separado de los ajustes, para encontrarlo sin buscar. Dice con claridad qué tiene la familia (prueba
/// gratis, suscripción, código o solo los gratis), hasta cuándo y si se renueva; desde aquí se suscribe y se canjea
/// un código. Cambiar o cancelar se hace en la tienda (decidido el 19-nov-2026); restaurar queda en la oferta.
class MyPlanPage extends StatefulWidget {
  const MyPlanPage({super.key});

  @override
  State<MyPlanPage> createState() => _MyPlanPageState();
}

/// Fecha corta en español («26 nov 2026»).
String shortDate(DateTime d) {
  const months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', //
    'jul', 'ago', 'sept', 'oct', 'nov', 'dic',
  ];
  final l = d.toLocal();
  return '${l.day} ${months[l.month - 1]} ${l.year}';
}

/// Lo que se dice del plan de la familia (título y detalle), igual en «Mi plan» y en Ajustes.
({String title, String detail, bool active}) planSummary(AccessService access) {
  final e = access.entitlement;
  final now = DateTime.now();
  if (access.devAvailable && access.devUnlock) {
    return (
      title: 'Modo desarrollador',
      detail: 'Todo abierto sin pagar (solo en las versiones de prueba).',
      active: true,
    );
  }
  if (e.activeAt(now)) {
    final until = e.expiresAt;
    if (e.source == 'code') {
      return (
        title: 'Activa con un código',
        detail: until == null
            ? 'Todos los cuentos.'
            : 'Hasta el ${shortDate(until)}.',
        active: true,
      );
    }
    if (e.trial) {
      return (
        title: 'Prueba gratis',
        detail: until == null
            ? 'Todos los cuentos.'
            : e.autoRenewing
                ? 'Termina el ${shortDate(until)}. Si no la cancelas antes en $storeName, empieza la suscripción. Te avisamos 2 días antes.'
                : 'Termina el ${shortDate(until)} y no se cobrará: ya la cancelaste.',
        active: true,
      );
    }
    return (
      title: 'Suscripción activa',
      detail: until == null
          ? 'Todos los cuentos.'
          : e.autoRenewing
              ? 'Se renueva sola el ${shortDate(until)}.'
              : 'Cancelada: sigue abierta hasta el ${shortDate(until)}.',
      active: true,
    );
  }
  return (
    title: 'Sin suscripción',
    detail:
        '${access.freeStories.length} cuentos gratis y completos. Con la suscripción, todos los cuentos y los nuevos que vayan llegando.',
    active: false,
  );
}

class _MyPlanPageState extends State<MyPlanPage> {
  PurchaseGateway? _purchases;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = PurchasesScope.of(context);
    if (p != _purchases) {
      _purchases?.removeListener(_changed);
      _purchases = p?..addListener(_changed);
    }
  }

  @override
  void dispose() {
    _purchases?.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    if (_purchases?.state == PurchaseState.done &&
        AccessScope.read(context).premium) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Listo: tu suscripción está al día.')));
    }
  }

  Future<void> _redeem() async {
    final messenger = ScaffoldMessenger.of(context);
    final handled = await _purchases?.redeemWithStore() ?? false;
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(
        content: Text(handled
            ? 'Cuando termines de canjear el código en la tienda, vuelve a $appName: se abre solo.'
            : 'Los códigos se canjean en la tienda de tu teléfono.')));
    // Al volver de la tienda se buscan las compras (el código canjeado), sin botón de restaurar
    if (handled) {
      late final AppLifecycleListener listener;
      listener = AppLifecycleListener(onResume: () {
        listener.dispose();
        _purchases?.restore();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final access = AccessScope.of(context);
    final s = planSummary(access);
    final busy = switch (_purchases?.state) {
      PurchaseState.buying ||
      PurchaseState.verifying ||
      PurchaseState.loading =>
        true,
      _ => false,
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi plan'),
        backgroundColor: Colors.transparent,
      ),
      extendBodyBehindAppBar: true,
      body: NightBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              PlanStatusCard(
                key: const Key('my-plan-status'),
                title: s.title,
                detail: s.detail,
                active: s.active,
              ),
              const SizedBox(height: 20),
              if (!access.premium) ...[
                SizedBox(
                  height: 60,
                  child: FilledButton.icon(
                    key: const Key('my-plan-subscribe'),
                    onPressed: () => openPaywall(context),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                      textStyle: text.titleLarge!
                          .copyWith(fontWeight: FontWeight.w800),
                    ),
                    icon: const Icon(Icons.workspace_premium),
                    label: const Text('Ver planes'),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _Action(
                key: const Key('my-plan-redeem'),
                icon: Icons.redeem,
                title: 'Canjear un código',
                subtitle: 'Los códigos de regalo se canjean en $storeName.',
                onTap: busy ? null : _redeem,
              ),
              if (_purchases?.message != null) ...[
                const SizedBox(height: 10),
                Text(_purchases!.message!,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium!.copyWith(color: Palette.amber)),
              ],
              if (access.devAvailable) ...[
                const SizedBox(height: 12),
                SwitchListTile(
                  key: const Key('dev-unlock'),
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.developer_mode),
                  title: const Text('Modo desarrollador'),
                  subtitle: const Text(
                      'Abre todos los cuentos sin pagar. Solo existe en las versiones de prueba, no en la de la tienda.'),
                  value: access.devUnlock,
                  onChanged: access.setDevUnlock,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// La tarjeta del estado del plan: dorada si está activo.
class PlanStatusCard extends StatelessWidget {
  const PlanStatusCard({
    super.key,
    required this.title,
    required this.detail,
    required this.active,
    this.onTap,
  });

  final String title;
  final String detail;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final dark = active ? const Color(0xFF2A1A05) : Palette.cream;
    return Material(
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: active
                ? const [Color(0xFFFFD98A), Color(0xFFF5A84B)]
                : [Palette.card, Palette.cardSoft],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Icon(active ? Icons.workspace_premium : Icons.lock_open,
                    size: 40, color: active ? dark : Palette.amber),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          key: const Key('subscription-status'),
                          style: text.titleLarge!.copyWith(
                              fontWeight: FontWeight.w800, color: dark)),
                      const SizedBox(height: 4),
                      Text(detail,
                          style: text.bodyMedium!
                              .copyWith(color: dark.withValues(alpha: 0.85))),
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(Icons.chevron_right, color: dark.withValues(alpha: 0.8)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
        color: Palette.card,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: Icon(icon, color: Palette.amber),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle),
          onTap: onTap,
          enabled: onTap != null,
        ),
      );
}
