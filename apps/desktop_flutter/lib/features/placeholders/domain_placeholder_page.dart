import 'package:flutter/material.dart';

import '../../shared/widgets/app_shell.dart';

class DomainPlaceholderPage extends StatelessWidget {
  const DomainPlaceholderPage({
    required this.selectedIndex,
    required this.title,
    required this.description,
    super.key,
  });

  final int selectedIndex;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedIndex: selectedIndex,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(description, style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
