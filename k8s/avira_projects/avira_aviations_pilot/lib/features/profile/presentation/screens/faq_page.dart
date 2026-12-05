import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

class FaqPage extends StatefulWidget {
  const FaqPage({super.key});

  // All FAQ items flattened from the original _sections list
  static const _items = [
    _FaqItem(
      q: 'How do I request aviation fuel?',
      a: 'Go to the Home screen and tap "Request Fuel". Select your airport, choose an available supplier, fill in the fueling details (fuel type, quantity, date/time, terminal), and proceed to payment. Your request is sent once payment is held in escrow.',
    ),
    _FaqItem(
      q: 'What airports are currently supported?',
      a: 'You can browse supported airports from the Airports tab. We are continuously expanding our network. If your airport is not listed, contact support and we\'ll prioritise it.',
    ),
    _FaqItem(
      q: 'Do I need to verify my identity?',
      a: 'Yes. A valid pilot licence number is required during onboarding. This ensures only authorised crew can place fuel orders on the platform.',
    ),
    _FaqItem(
      q: 'How does payment work?',
      a: 'Avira uses TrustAp escrow. When you confirm a fuel request, the payment is held securely and only released to the supplier after you confirm the fueling is complete. You are protected at every step.',
    ),
    _FaqItem(
      q: 'What payment methods are accepted?',
      a: 'We support major credit and debit cards via TrustAp\'s secure payment gateway. Additional payment methods are being added — check the app for updates.',
    ),
    _FaqItem(
      q: 'When is my card charged?',
      a: 'Your card is charged when you confirm the fuel request on the payment screen. The funds are held in escrow and are only released to the supplier once you verify delivery.',
    ),
    _FaqItem(
      q: 'Can I get a refund?',
      a: 'If a supplier rejects your request or you cancel before the supplier accepts, the full amount is returned within 3–5 business days. For disputes after acceptance, contact support.',
    ),
    _FaqItem(
      q: 'How do I track my order?',
      a: 'From the Orders tab, tap any active order to open the tracking screen. You\'ll see a live status timeline: Request Sent → Supplier Acceptance → Fueling in Progress → Completed.',
    ),
    _FaqItem(
      q: 'How do I confirm delivery?',
      a: 'Once the supplier marks the fueling as complete, you\'ll see a "Confirm Fueling" button on the Order Details screen. Tap it to release the escrow payment to the supplier.',
    ),
    _FaqItem(
      q: 'Can I cancel an order?',
      a: 'You can cancel a pending order from the Order Details screen before the supplier accepts it. Once accepted, cancellation requires contacting support.',
    ),
    _FaqItem(
      q: 'How are suppliers vetted?',
      a: 'All fuel suppliers on Avira are verified and licensed. We review their certifications, insurance, and service history before onboarding them to the platform.',
    ),
    _FaqItem(
      q: 'Can I rate a supplier?',
      a: 'Yes. After a completed order you can view the supplier profile and see community ratings. Rating functionality is being rolled out — stay tuned.',
    ),
    _FaqItem(
      q: 'How do I change my password?',
      a: 'Go to Profile → Change Password. Enter your current password and choose a new one of at least 8 characters.',
    ),
    _FaqItem(
      q: 'How do I delete my account?',
      a: 'Go to Profile → Edit Profile → Delete Account, or Profile → Change Password page. Type "DELETE MY ACCOUNT" to confirm. Your data is retained for 30 days before permanent deletion.',
    ),
    _FaqItem(
      q: 'Is my data secure?',
      a: 'Yes. All data is encrypted in transit and at rest via Supabase\'s enterprise-grade infrastructure. Payment data is handled exclusively by TrustAp and never stored on our servers.',
    ),
  ];

  @override
  State<FaqPage> createState() => _FaqPageState();
}

class _FaqPageState extends State<FaqPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = FaqPage._items.where((item) {
      final q = _query.toLowerCase();
      return item.q.toLowerCase().contains(q) ||
          item.a.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          _FaqHeader(),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: AppInputField.search(
                hint: 'Search frequently asked questions...',
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.xxl,
              ),
              itemCount: filtered.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) => _FaqTile(item: filtered[index]),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _FaqHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.only(
        top: topPadding + AppSpacing.md,
        left: AppSpacing.md,
        right: AppSpacing.md,
        bottom: AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandGradientStart, AppColors.brandGradientEnd],
        ),
        image: DecorationImage(
          image: AssetImage('assets/images/app_bar_background-566ec7.png'),
          fit: BoxFit.cover,
          opacity: 0.15,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(AppDimensions.radiusXl),
          bottomRight: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
      child: Row(
        children: [
          AppGlassButton(
            icon: LucideIcons.arrowLeft,
            onTap: () => context.pop(),
            semanticsLabel: 'Back',
          ),
          const Expanded(
            child: Text(
              'FAQ',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

// ─── Data ─────────────────────────────────────────────────────────────────────

class _FaqItem {
  final String q;
  final String a;

  const _FaqItem({required this.q, required this.a});
}

// ─── FAQ Tile (Accordion) ─────────────────────────────────────────────────────

class _FaqTile extends StatefulWidget {
  final _FaqItem item;

  const _FaqTile({required this.item});

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _ctrl;
  late final Animation<double> _heightFactor;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _heightFactor = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    _expanded ? _ctrl.forward() : _ctrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: _toggle,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      widget.item.q,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      LucideIcons.chevronDown,
                      size: 20,
                      color: AppColors.inkSubtle,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizeTransition(
            sizeFactor: _heightFactor,
            axisAlignment: -1,
            child: Column(
              children: [
                const Divider(height: 1, color: AppColors.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Text(
                    widget.item.a,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.inkMuted,
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
