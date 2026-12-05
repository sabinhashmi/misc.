import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class TermsAndConditionsScreen extends StatelessWidget {
  const TermsAndConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        elevation: 1,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.brand,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          ),
          child: IconButton(
            icon: const Icon(
              LucideIcons.arrowLeft,
              color: AppColors.canvas,
              size: AppDimensions.iconMd,
            ),
            onPressed: () => context.pop(),
          ),
        ),
        title: Text(
          'Terms and Conditions',
          style: AppTextStyles.heading3.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Terms of Service',
              style: AppTextStyles.display.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Welcome to Avira Aviation! These Terms of Service govern your use of our application. By accessing or using Avira Aviation, you agree to comply with these terms. If you do not agree with any part of these terms, please refrain from using our services.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('1. Acceptance of Terms', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'By using Avira Aviation, you acknowledge that you have read, understood, and agree to be bound by these Terms of Service. These terms may be updated periodically, and your continued use of the application constitutes acceptance of any changes.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('2. Description of Service', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Avira Aviation provides a platform for aviation enthusiasts and professionals to access flight information, track aircraft, and engage with a community of like-minded individuals. The application may include features such as flight tracking, weather updates, and user profiles.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('3. User Accounts', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'To access certain features of Avira Aviation, you may be required to create a user account. You are responsible for maintaining the confidentiality of your account information and for all activities that occur under your account. Notify us immediately of any unauthorized use or security breaches.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('4. User Conduct', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'You agree to use Avira Aviation in compliance with all applicable laws and regulations. You shall not engage in any activity that disrupts or interferes with the proper functioning of the application or infringes upon the rights of others. Prohibited conduct includes, but is not limited to, unauthorized access, data scraping, and transmitting malicious content.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('5. Intellectual Property', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'All content and materials available on Avira Aviation, including but not limited to logos, trademarks, and software, are the property of Avira Aviation or its licensors. You may not reproduce, distribute, or modify any content without prior written consent.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('6. Privacy Policy', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Your privacy is important to us. Our Privacy Policy outlines how we collect, use, and protect your personal information. By using Avira Aviation, you consent to the practices described in our Privacy Policy.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('7. Disclaimer of Warranties', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Avira Aviation is provided on an "as is" and "as available" basis. We make no warranties, express or implied, regarding the accuracy, reliability, or availability of the application. Your use of Avira Aviation is at your own risk.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('8. Limitation of Liability', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'In no event shall Avira Aviation or its affiliates be liable for any direct, indirect, incidental, special, or consequential damages arising out of or in connection with your use of the application. This includes, but is not limited to, damages for loss of profits, data, or other intangible losses.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('9. Termination', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'We reserve the right to suspend or terminate your access to Avira Aviation at any time, with or without cause. Upon termination, your right to use the application will immediately cease.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('10. Governing Law', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'These Terms of Service shall be governed by and construed in accordance with the laws of the jurisdiction in which Avira Aviation is based, without regard to its conflict of law principles.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('11. Contact Information', style: AppTextStyles.heading2),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'If you have any questions or concerns regarding these Terms of Service, please contact us at support@aviraaviation.com.',
              style: AppTextStyles.bodyLg.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
