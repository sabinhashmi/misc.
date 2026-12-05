import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

/// Standardized dialog component with consistent styling and behavior
class AppDialog extends StatelessWidget {
  final String? title;
  final String? content;
  final Widget? contentWidget;
  final List<AppDialogAction> actions;
  final bool barrierDismissible;
  final Widget? icon;

  const AppDialog({
    super.key,
    this.title,
    this.content,
    this.contentWidget,
    this.actions = const [],
    this.barrierDismissible = true,
    this.icon,
  });

  // Named constructors for common dialog types
  AppDialog.confirmation({
    super.key,
    required this.title,
    required this.content,
    required VoidCallback onConfirm,
    VoidCallback? onCancel,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDestructive = false,
  }) : contentWidget = null,
       barrierDismissible = true,
       icon = null,
       actions = [
         AppDialogAction(
           text: cancelText,
           onPressed: onCancel,
           variant: AppButtonVariant.text,
         ),
         AppDialogAction(
           text: confirmText,
           onPressed: onConfirm,
           variant: isDestructive
               ? AppButtonVariant.destructive
               : AppButtonVariant.primary,
         ),
       ];

  AppDialog.alert({
    super.key,
    required this.title,
    required this.content,
    VoidCallback? onOk,
    String okText = 'OK',
  }) : contentWidget = null,
       barrierDismissible = true,
       icon = null,
       actions = [
         AppDialogAction(
           text: okText,
           onPressed: onOk,
           variant: AppButtonVariant.primary,
         ),
       ];

  AppDialog.error({
    super.key,
    required this.title,
    required this.content,
    VoidCallback? onOk,
    String okText = 'OK',
  }) : contentWidget = null,
       barrierDismissible = true,
       icon = const Icon(Icons.error, color: AppColors.error, size: 48),
       actions = [
         AppDialogAction(
           text: okText,
           onPressed: onOk,
           variant: AppButtonVariant.primary,
         ),
       ];

  AppDialog.success({
    super.key,
    required this.title,
    required this.content,
    VoidCallback? onOk,
    String okText = 'OK',
  }) : contentWidget = null,
       barrierDismissible = true,
       icon = const Icon(Icons.check_circle, color: Colors.green, size: 48),
       actions = [
         AppDialogAction(
           text: okText,
           onPressed: onOk,
           variant: AppButtonVariant.primary,
         ),
       ];

  static Future<T?> show<T>({
    required BuildContext context,
    required AppDialog dialog,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: dialog.barrierDismissible,
      builder: (context) => dialog,
    );
  }

  static Future<bool?> showConfirmation({
    required BuildContext context,
    required String title,
    required String content,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDestructive = false,
  }) {
    return show<bool>(
      context: context,
      dialog: AppDialog(
        title: title,
        content: content,
        actions: [
          AppDialogAction(
            text: cancelText,
            onPressed: () => Navigator.of(context).pop(false),
            variant: AppButtonVariant.text,
          ),
          AppDialogAction(
            text: confirmText,
            onPressed: () => Navigator.of(context).pop(true),
            variant: isDestructive
                ? AppButtonVariant.destructive
                : AppButtonVariant.primary,
          ),
        ],
      ),
    );
  }

  static Future<void> showAlert({
    required BuildContext context,
    required String title,
    required String content,
    String okText = 'OK',
  }) {
    return show(
      context: context,
      dialog: AppDialog(
        title: title,
        content: content,
        actions: [
          AppDialogAction(
            text: okText,
            onPressed: () => Navigator.of(context).pop(),
            variant: AppButtonVariant.primary,
          ),
        ],
      ),
    );
  }

  static Future<void> showError({
    required BuildContext context,
    required String title,
    required String content,
    String okText = 'OK',
  }) {
    return show(
      context: context,
      dialog: AppDialog.error(
        title: title,
        content: content,
        onOk: () => Navigator.of(context).pop(),
        okText: okText,
      ),
    );
  }

  static Future<void> showComingSoon({
    required BuildContext context,
    required String featureName,
  }) {
    return showAlert(
      context: context,
      title: 'Coming Soon',
      content: '$featureName is coming in a future update.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[icon!, const SizedBox(height: AppSpacing.lg)],
            if (title != null) ...[
              Text(
                title!,
                style: AppTextStyles.heading2.copyWith(color: AppColors.ink),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (content != null) ...[
              Text(
                content!,
                style: AppTextStyles.bodyMd.copyWith(color: AppColors.inkMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (contentWidget != null) ...[
              contentWidget!,
              const SizedBox(height: AppSpacing.lg),
            ],
            if (actions.isNotEmpty) ...[
              Row(
                mainAxisAlignment: actions.length == 1
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.spaceEvenly,
                children: actions.map((action) {
                  return Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: AppButton(
                        text: action.text,
                        onPressed: action.onPressed,
                        variant: action.variant,
                        size: AppButtonSize.medium,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AppDialogAction {
  final String text;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;

  const AppDialogAction({
    required this.text,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
  });
}

/// Bottom sheet component with consistent styling
class AppBottomSheet extends StatelessWidget {
  final String? title;
  final Widget child;
  final bool isDismissible;
  final bool enableDrag;
  final double? height;

  const AppBottomSheet({
    super.key,
    this.title,
    required this.child,
    this.isDismissible = true,
    this.enableDrag = true,
    this.height,
  });

  static Future<T?> show<T>({
    required BuildContext context,
    required AppBottomSheet bottomSheet,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isDismissible: bottomSheet.isDismissible,
      enableDrag: bottomSheet.enableDrag,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => bottomSheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (title != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: AppTextStyles.heading2.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppColors.inkMuted),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.border),
          ],
          Flexible(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Action sheet for presenting multiple options
class AppActionSheet extends StatelessWidget {
  final String? title;
  final String? message;
  final List<AppActionSheetAction> actions;

  const AppActionSheet({
    super.key,
    this.title,
    this.message,
    required this.actions,
  });

  static Future<T?> show<T>({
    required BuildContext context,
    required AppActionSheet actionSheet,
  }) {
    return AppBottomSheet.show<T>(
      context: context,
      bottomSheet: AppBottomSheet(title: actionSheet.title, child: actionSheet),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message != null) ...[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              message!,
              style: AppTextStyles.bodyMd.copyWith(color: AppColors.inkMuted),
              textAlign: TextAlign.center,
            ),
          ),
          const Divider(color: AppColors.border),
        ],
        ...actions.map((action) {
          return ListTile(
            leading: action.icon,
            title: Text(
              action.title,
              style: AppTextStyles.bodyMd.copyWith(
                color: action.isDestructive ? AppColors.error : AppColors.ink,
              ),
            ),
            onTap: () {
              Navigator.of(context).pop();
              action.onPressed?.call();
            },
          );
        }),
        const SizedBox(height: AppSpacing.md),
        AppButton.outline(
          text: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
          isFullWidth: true,
        ),
      ],
    );
  }
}

class AppActionSheetAction {
  final String title;
  final Widget? icon;
  final VoidCallback? onPressed;
  final bool isDestructive;

  const AppActionSheetAction({
    required this.title,
    this.icon,
    this.onPressed,
    this.isDestructive = false,
  });
}
