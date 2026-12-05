import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider to manage AppBar actions dynamically
class AppBarActionsNotifier extends Notifier<List<Widget>?> {
  @override
  List<Widget>? build() {
    return null;
  }

  void setActions(List<Widget>? actions) {
    state = actions;
  }

  void clearActions() {
    state = null;
  }
}

final appBarActionsProvider =
    NotifierProvider<AppBarActionsNotifier, List<Widget>?>(() {
      return AppBarActionsNotifier();
    });
