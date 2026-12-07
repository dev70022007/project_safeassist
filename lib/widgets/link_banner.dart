import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/theme.dart';

/// Persistent link state banner shown on every screen (Section 3.1).
///
/// Displays both an icon and a text label (Section 6 NFR3).
class LinkBanner extends StatelessWidget {
  const LinkBanner({super.key, required this.linkState});

  final LinkState linkState;

  @override
  Widget build(BuildContext context) {
    final visual = AppTheme.visualForLinkState(linkState);
    return Semantics(
      liveRegion: true,
      label: 'Link state: ${visual.label}',
      child: Container(
        width: double.infinity,
        color: visual.backgroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(visual.icon, color: visual.foregroundColor, size: 22),
            const SizedBox(width: 10),
            Text(
              'Link: ${visual.label}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: visual.foregroundColor,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
