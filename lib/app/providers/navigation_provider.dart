import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider for the currently selected navigation pane index in the main workbench.
final selectedPaneIndexProvider = StateProvider<int>((ref) => 0);

/// Provider for the currently selected activity-bar item.
///
/// This drives the left side panel in the IDE workbench (Tests Explorer,
/// Search, Source Control, etc.).
final selectedActivityIndexProvider = StateProvider<int>((ref) => 0);

/// Whether the side panel (Tests Explorer, etc.) is currently visible.
final sidePanelVisibleProvider = StateProvider<bool>((ref) => true);
