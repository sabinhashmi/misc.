import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:flutter/material.dart';

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AviAppBar(title: 'About Avira'),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    'About Avira Aviation',
                    style: AppTextStyles.h1.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                _buildSectionTitle(context, 'Our Mission'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    '''At Avira Aviation, our mission is to revolutionize the aviation industry by providing innovative and reliable solutions that enhance safety, efficiency, and sustainability. We are committed to empowering pilots, airlines, and aviation professionals with cutting-edge technology and data-driven insights to optimize their operations and achieve their goals.''',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.inkMuted,
                      height: 1.7,
                    ),
                  ),
                ),
                _buildSectionTitle(context, 'Our Team'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    '''Our team comprises experienced aviation experts, software engineers, data scientists, and designers who are passionate about aviation and dedicated to delivering exceptional products and services. We foster a collaborative and innovative environment where every team member's expertise contributes to our collective success.''',
                    style: AppTextStyles.bodyLg.copyWith(
                      color: AppColors.inkMuted,
                      height: 1.7,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: [
                      _buildTeamMemberCard(
                        'Ethan Carter',
                        'CEO',
                        'assets/images/avatars/ethan_carter.png',
                      ),
                      _buildTeamMemberCard(
                        'Olivia Bennett',
                        'Head of Engineering',
                        'assets/images/avatars/olivia_bennett.png',
                      ),
                      _buildTeamMemberCard(
                        'Noah Thompson',
                        'Lead Data Scientist',
                        'assets/images/avatars/noah_thompson.png',
                      ),
                      _buildTeamMemberCard(
                        'Ava Harper',
                        'Product Designer',
                        'assets/images/avatars/ava_harper.png',
                      ),
                    ],
                  ),
                ),
                _buildSectionTitle(context, 'Our Values'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    '''We are guided by a set of core values that define our culture and drive our actions: 
* **Innovation:** We embrace creativity and continuously seek new ways to improve our products and services. 
* **Reliability:** We are committed to delivering solutions that our customers can trust and depend on. 
* **Customer Focus:** We prioritize our customers' needs and strive to exceed their expectations. 
* **Collaboration:** We work together as a team, leveraging our diverse skills and perspectives. 
* **Integrity:** We conduct our business with honesty, transparency, and ethical principles.''',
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
                    '''We'd love to hear from you! Whether you have questions, feedback, or are interested in partnering with us, please reach out: 
* **Email:** contact@aviraviation.com 
* **Phone:** (555) 123-4567 
* **Address:** 123 Aviation Way, Suite 456, Anytown, CA 91234''',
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

  Widget _buildTeamMemberCard(String name, String role, String imagePath) {
    return Container(
      width: 150, // Adjust width as needed
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(AppSpacing.sm),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          CircleAvatar(radius: 40, backgroundImage: AssetImage(imagePath)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            name,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          Text(
            role,
            style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
