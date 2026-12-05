import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:flutter/material.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AviAppBar(title: 'Privacy Policy'),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    'Privacy Policy',
                    style: AppTextStyles.h1.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    'This Privacy Policy describes how Avira Aviation ("we," "us," or "our") collects, uses, and shares information about you when you use our application (the "App").',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.inkMuted,
                      height: 1.7,
                    ),
                  ),
                ),
                _buildSectionTitle(context, 'Information We Collect'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    'We collect information you provide directly to us, such as when you create an account, update your profile, or contact us. This may include your name, email address, and any other information you choose to provide.',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.inkMuted,
                      height: 1.7,
                    ),
                  ),
                ),
                _buildSectionTitle(context, 'How We Use Your Information'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    'We use the information we collect to provide, maintain, and improve the App, to communicate with you, and to personalize your experience. We may also use your information for research and analytics purposes.',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.inkMuted,
                      height: 1.7,
                    ),
                  ),
                ),
                _buildSectionTitle(context, 'Sharing Your Information'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    'We may share your information with third-party service providers who assist us in operating the App, conducting our business, or servicing you. We may also share information if required by law or to protect our rights and interests.',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.inkMuted,
                      height: 1.7,
                    ),
                  ),
                ),
                _buildSectionTitle(context, 'Your Choices'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    'You may update or correct your account information at any time by logging into your account. You may also opt-out of receiving promotional communications from us by following the instructions in those communications.',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.inkMuted,
                      height: 1.7,
                    ),
                  ),
                ),
                _buildSectionTitle(context, 'Changes to This Policy'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    'We may update this Privacy Policy from time to time. We will notify you of any changes by posting the new Privacy Policy on the App. Your continued use of the App after any changes constitutes your acceptance of the new Privacy Policy.',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.inkMuted,
                      height: 1.7,
                    ),
                  ),
                ),
                _buildSectionTitle(context, 'Contact Us'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    'If you have any questions about this Privacy Policy, please contact us at support@aviraaviation.com.',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.inkMuted,
                      height: 1.7,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Text(
        title,
        style: AppTextStyles.h2.copyWith(color: AppColors.ink),
      ),
    );
  }
}
