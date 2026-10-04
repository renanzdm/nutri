import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../theme/app_theme.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    required this.selectedIndex,
    required this.child,
    this.moduleNavigation = false,
    this.onModuleSelected,
    this.onReset,
    super.key,
  });

  final int selectedIndex;
  final Widget child;
  final bool moduleNavigation;
  final ValueChanged<int>? onModuleSelected;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          _ShellNavigation(
            selectedIndex: selectedIndex,
            moduleNavigation: moduleNavigation,
            onReset: onReset,
            onDestinationSelected: (index) {
              if (moduleNavigation) {
                onModuleSelected?.call(index);
                return;
              }
              final route = AppRoute.fromIndex(index);
              Navigator.of(context).pushReplacementNamed(route.path);
            },
          ),
          Expanded(
            child: ColoredBox(
              color: AppTheme.background,
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(28),
                  bottomLeft: Radius.circular(28),
                ),
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShellNavigation extends StatelessWidget {
  const _ShellNavigation({
    required this.selectedIndex,
    required this.moduleNavigation,
    required this.onDestinationSelected,
    this.onReset,
  });

  final int selectedIndex;
  final bool moduleNavigation;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final destinations = moduleNavigation
        ? const [
            NavigationRailDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description_outlined),
              label: Text('Entrada'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.eco_outlined),
              selectedIcon: Icon(Icons.eco_outlined),
              label: Text('Alimentos'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view),
              label: Text('Formulação'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.local_cafe),
              selectedIcon: Icon(Icons.local_cafe),
              label: Text('Misturador'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.attach_money_outlined),
              selectedIcon: Icon(Icons.attach_money),
              label: Text('Rentabilidade'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description_outlined),
              label: Text('Relatórios'),
            ),
          ]
        : const [
            NavigationRailDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: Text('Visão geral'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.verified_user_outlined),
              selectedIcon: Icon(Icons.verified_user),
              label: Text('Licença'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.calculate_outlined),
              selectedIcon: Icon(Icons.calculate),
              label: Text('Nutrição'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: Text('Ajustes'),
            ),
          ];
    return SizedBox(
      width: 240,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/branding/boi888_sidebar_background.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 14, 22),
          child: Column(
            children: [
              Image.asset(
                'assets/branding/boi888_logo_transparent.png',
                height: 120,
              ),
              const Center(
                child: Text(
                  'BOI 888',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(
                height: 100,
              ),
              Expanded(
                child: _ShellDestinationList(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onDestinationSelected,
                  destinations: destinations,
                ),
              ),
              TextButton.icon(
                onPressed: onReset,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Restaurar padrões'),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShellDestinationList extends StatelessWidget {
  const _ShellDestinationList({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<NavigationRailDestination> destinations;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(top: 8),
      itemCount: destinations.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final destination = destinations[index];
        final selected = index == selectedIndex;

        return Semantics(
          button: true,
          selected: selected,
          label: destination.label is Text
              ? (destination.label as Text).data
              : null,
          child: SizedBox(
            height: 52,
            child: Stack(
              children: [
                Positioned.fill(
                  left: -4,
                  child: Visibility(
                    visible: selected,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 0,
                  child: Material(
                    color: selected ? AppTheme.card : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () => onDestinationSelected(index),
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        height: 52,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              IconTheme(
                                data: IconThemeData(
                                  color: selected
                                      ? AppTheme.foreground
                                      : Colors.white70,
                                  size: 24,
                                ),
                                child: selected
                                    ? destination.selectedIcon
                                    : destination.icon,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: DefaultTextStyle.merge(
                                  style: TextStyle(
                                    fontSize: 20.0,
                                    color: selected
                                        ? AppTheme.foreground
                                        : Colors.white70,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                  child: destination.label,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
