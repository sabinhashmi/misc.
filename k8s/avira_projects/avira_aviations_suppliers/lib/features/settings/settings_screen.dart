import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';
import 'package:avira_aviations_suppliers/shared/providers/app_providers.dart';

// ---------------------------------------------------------------------------
// SettingsScreen
// ---------------------------------------------------------------------------

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final isHQUser = ref.watch(isHQUserProvider);

    // HQ admins get an extra "Team" tab between Organisation and Notifications.
    final tabs = isHQUser
        ? const ['Profile', 'Organisation', 'Team', 'Notifications', 'Security']
        : const ['Profile', 'Organisation', 'Notifications', 'Security'];

    Widget tabBody() {
      if (isHQUser) {
        return switch (_tab) {
          0 => const _ProfileTab(),
          1 => const _OrgTab(),
          2 => const _TeamTab(),
          3 => const _NotificationsTab(),
          4 => const _SecurityTab(),
          _ => const SizedBox.shrink(),
        };
      }
      return switch (_tab) {
        0 => const _ProfileTab(),
        1 => const _OrgLockedTab(),
        2 => const _NotificationsTab(),
        3 => const _SecurityTab(),
        _ => const SizedBox.shrink(),
      };
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DSPageHeader(
            title: 'Settings',
            subtitle: isHQUser
                ? 'Manage your account, organisation, and preferences'
                : 'Manage your account and preferences',
          ),
          const SizedBox(height: AppSpacing.xl),
          DSTabs(
            tabs: tabs,
            selectedIndex: _tab,
            onChanged: (i) => setState(() => _tab = i),
            variant: TabVariant.underline,
          ),
          const SizedBox(height: AppSpacing.xl),
          Expanded(child: SingleChildScrollView(child: tabBody())),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Profile Tab
// ---------------------------------------------------------------------------

class _ProfileTab extends ConsumerStatefulWidget {
  const _ProfileTab();

  @override
  ConsumerState<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<_ProfileTab> {
  late final _nameCtrl = TextEditingController();
  late final _phoneCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final profile = await Supabase.instance.client
          .from('profiles')
          .select('full_name, phone')
          .eq('id', user.id)
          .maybeSingle();
      if (profile != null && mounted) {
        _nameCtrl.text = profile['full_name'] as String? ?? '';
        _phoneCtrl.text = profile['phone'] as String? ?? '';
      }
    } catch (_) {
      // Fallback to metadata if profiles query fails
      _nameCtrl.text = user.userMetadata?['full_name'] as String? ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final email = user?.email ?? '';
    final initials = _nameCtrl.text.isNotEmpty
        ? _nameCtrl.text.trim()[0].toUpperCase()
        : email.isNotEmpty
        ? email[0].toUpperCase()
        : 'A';
    final role = user?.userMetadata?['role'] as String? ?? 'supplier_hq';

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar row
          Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.accentSubtle,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: AppTypography.heading.copyWith(
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _nameCtrl.text.isNotEmpty ? _nameCtrl.text : email,
                    style: AppTypography.subheading,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  DSBadge(
                    label: role == 'supplier_hq' ? 'HQ Admin' : 'Operations',
                    variant: BadgeVariant.neutral,
                  ),
                ],
              ),
              const Spacer(),
              DSButton(
                label: 'Upload photo',
                variant: ButtonVariant.ghost,
                size: ButtonSize.sm,
                icon: const Icon(LucideIcons.upload, size: 14),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Photo upload coming soon'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),

          // Form
          DSInput(
            label: 'Full Name',
            controller: _nameCtrl,
            prefixIcon: const Icon(LucideIcons.user, size: 16),
          ),
          const SizedBox(height: AppSpacing.md),
          DSInput(
            label: 'Email',
            hint: email,
            readOnly: true,
            prefixIcon: const Icon(LucideIcons.mail, size: 16),
          ),
          const SizedBox(height: AppSpacing.md),
          DSInput(
            label: 'Phone',
            hint: '+44 7700 900000',
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            prefixIcon: const Icon(LucideIcons.phone, size: 16),
          ),
          const SizedBox(height: AppSpacing.xxl),
          DSButton(
            label: 'Save Changes',
            variant: ButtonVariant.primary,
            isLoading: _saving,
            onPressed: _saving
                ? null
                : () async {
                    final user = Supabase.instance.client.auth.currentUser;
                    if (user == null) return;
                    if (_nameCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Name cannot be empty'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      return;
                    }
                    final messenger = ScaffoldMessenger.of(context);
                    setState(() => _saving = true);
                    try {
                      await saveProfile(
                        userId: user.id,
                        fullName: _nameCtrl.text,
                        phone: _phoneCtrl.text,
                      );
                      if (mounted) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Profile saved'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Error: $e'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Organisation Tab — locked view for L1 agents
// ---------------------------------------------------------------------------

class _OrgLockedTab extends StatelessWidget {
  const _OrgLockedTab();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: DSCard(
        variant: CardVariant.bordered,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: const Icon(
                LucideIcons.lock,
                size: 28,
                color: AppColors.inkSubtle,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Admin Privileges Required', style: AppTypography.subheading),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Organisation settings — including company name, pricing, and account configuration — can only be modified by an HQ Admin (L0).',
              style: AppTypography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            DSCard(
              variant: CardVariant.colored,
              accentColor: AppColors.accent,
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.shieldCheck,
                    size: 16,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Contact your HQ Administrator to make changes to these settings.',
                      style: AppTypography.caption,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Organisation Tab
// ---------------------------------------------------------------------------

class _OrgTab extends ConsumerStatefulWidget {
  const _OrgTab();

  @override
  ConsumerState<_OrgTab> createState() => _OrgTabState();
}

class _OrgTabState extends ConsumerState<_OrgTab> {
  bool _fetchingToken = false;
  bool _regenerating = false;
  bool _saving = false;
  String? _revealedToken;
  DateTime? _tokenExpiresAt;
  String? _hqId;
  late final _companyNameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadOrgData();
  }

  @override
  void dispose() {
    _companyNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadOrgData() async {
    final orgProfile = await ref.read(orgProfileProvider.future);
    if (orgProfile != null && mounted) {
      setState(() {
        _hqId = orgProfile['id'] as String?;
        _companyNameCtrl.text = orgProfile['company_name'] as String? ?? '';
      });
    }
  }

  Future<void> _fetchToken() async {
    final user = Supabase.instance.client.auth.currentUser;
    final hqId = user?.userMetadata?['hq_id'] as String?;
    if (hqId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('HQ ID not found in your account'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _fetchingToken = true);
    try {
      final info = await getHqTokenInfo(hqId);
      final token = info['access_token'] as String?;
      final expiresRaw = info['token_expires_at'] as String?;
      if (token != null && mounted) {
        setState(() {
          _revealedToken = token;
          _tokenExpiresAt = expiresRaw != null
              ? DateTime.parse(expiresRaw).toLocal()
              : null;
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Token not found. You may not be the registered HQ owner.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _fetchingToken = false);
    }
  }

  Future<void> _regenerateToken() async {
    final user = Supabase.instance.client.auth.currentUser;
    final hqId = user?.userMetadata?['hq_id'] as String?;
    if (hqId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: AppColors.accentSubtle,
                        borderRadius: BorderRadius.circular(AppRadius.tag),
                      ),
                      child: const Icon(
                        LucideIcons.refreshCw,
                        size: 16,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Regenerate Access Token',
                      style: AppTypography.subheading,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'This will invalidate the current token immediately. '
                  'Any agents who have not yet signed up will need the new token.',
                  style: AppTypography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    DSButton(
                      label: 'Cancel',
                      variant: ButtonVariant.ghost,
                      onPressed: () => Navigator.of(ctx).pop(false),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    DSButton(
                      label: 'Regenerate',
                      variant: ButtonVariant.primary,
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _regenerating = true);
    try {
      final result = await refreshHqAccessToken(hqId);
      final token = result['access_token'] as String?;
      final expiresRaw = result['token_expires_at'] as String?;
      if (token != null && mounted) {
        setState(() {
          _revealedToken = token;
          _tokenExpiresAt = expiresRaw != null
              ? DateTime.parse(expiresRaw).toLocal()
              : null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Token regenerated — 8-hour window started'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _regenerating = false);
    }
  }

  String _formatExpiry(DateTime expiresAt) {
    final now = DateTime.now();
    final diff = expiresAt.difference(now);
    if (diff.isNegative) return 'Expired';
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    if (h > 0) return 'Expires in ${h}h ${m}m';
    return 'Expires in ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final tokenIsExpired =
        _tokenExpiresAt != null && _tokenExpiresAt!.isBefore(DateTime.now());

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DSInput(
            label: 'Company Name',
            hint: 'Avira Fuel Ltd',
            controller: _companyNameCtrl,
          ),
          const SizedBox(height: AppSpacing.md),
          const DSInput(
            label: 'Default Currency',
            hint: 'GBP £',
            readOnly: true,
          ),
          const SizedBox(height: AppSpacing.md),
          const DSInput(
            label: 'Timezone',
            hint: 'Europe/London',
            readOnly: true,
          ),
          const SizedBox(height: AppSpacing.xxl),
          DSButton(
            label: 'Save Changes',
            variant: ButtonVariant.primary,
            isLoading: _saving,
            onPressed: (_saving || _hqId == null)
                ? null
                : () async {
                    if (_companyNameCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Company name cannot be empty'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      return;
                    }
                    final messenger = ScaffoldMessenger.of(context);
                    setState(() => _saving = true);
                    try {
                      await saveOrgSettings(
                        hqId: _hqId!,
                        companyName: _companyNameCtrl.text,
                      );
                      if (mounted) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Organisation settings saved'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        ref.invalidate(orgProfileProvider);
                      }
                    } catch (e) {
                      if (mounted) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Error: $e'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
          ),

          // ── Agent Access Token ────────────────────────────────────────
          const SizedBox(height: AppSpacing.xxl),
          const Divider(color: AppColors.border),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Text(
                'AGENT ACCESS TOKEN',
                style: AppTypography.codeSmall.copyWith(
                  color: AppColors.inkSubtle,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const DSBadge(
                label: '8-hour window',
                variant: BadgeVariant.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Share this token with your operations staff when they sign up. '
            'Each token is valid for 8 hours. You can regenerate it at any time.',
            style: AppTypography.caption,
          ),
          const SizedBox(height: AppSpacing.md),

          if (_revealedToken != null) ...[
            // Token display
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: tokenIsExpired
                    ? AppColors.statusCancelledBg
                    : AppColors.accentSubtle,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(
                  color: tokenIsExpired
                      ? AppColors.statusCancelled.withValues(alpha: 0.4)
                      : AppColors.accent.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    tokenIsExpired
                        ? LucideIcons.keyRound
                        : LucideIcons.keyRound,
                    size: 14,
                    color: tokenIsExpired
                        ? AppColors.statusCancelled
                        : AppColors.accent,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _revealedToken!,
                      style: AppTypography.code.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                        color: tokenIsExpired
                            ? AppColors.statusCancelled
                            : AppColors.ink,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: _revealedToken!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Token copied to clipboard'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.tag),
                      ),
                      child: const Icon(
                        LucideIcons.copy,
                        size: 14,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Expiry row
            if (_tokenExpiresAt != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(
                    tokenIsExpired
                        ? LucideIcons.alertCircle
                        : LucideIcons.clock,
                    size: 12,
                    color: tokenIsExpired
                        ? AppColors.statusCancelled
                        : AppColors.inkSubtle,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Text(
                    _formatExpiry(_tokenExpiresAt!),
                    style: AppTypography.codeSmall.copyWith(
                      color: tokenIsExpired
                          ? AppColors.statusCancelled
                          : AppColors.inkSubtle,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: AppSpacing.md),

            // Actions row
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => setState(() => _revealedToken = null),
                  icon: const Icon(LucideIcons.eyeOff, size: 14),
                  label: const Text('Hide'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.inkMuted,
                    padding: EdgeInsets.zero,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                DSButton(
                  label: 'Regenerate Token',
                  variant: ButtonVariant.secondary,
                  size: ButtonSize.sm,
                  isLoading: _regenerating,
                  icon: const Icon(LucideIcons.refreshCw, size: 13),
                  onPressed: (_regenerating || _fetchingToken)
                      ? null
                      : _regenerateToken,
                ),
              ],
            ),
          ] else
            Row(
              children: [
                DSButton(
                  label: 'Show Access Token',
                  variant: ButtonVariant.secondary,
                  isLoading: _fetchingToken,
                  icon: const Icon(LucideIcons.keyRound, size: 14),
                  onPressed: _fetchingToken ? null : _fetchToken,
                ),
                const SizedBox(width: AppSpacing.md),
                DSButton(
                  label: 'Regenerate Token',
                  variant: ButtonVariant.ghost,
                  size: ButtonSize.sm,
                  isLoading: _regenerating,
                  icon: const Icon(LucideIcons.refreshCw, size: 13),
                  onPressed: (_regenerating || _fetchingToken)
                      ? null
                      : _regenerateToken,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Team Tab — L0 only: view, suspend, and reinstate L1 agents
// ---------------------------------------------------------------------------

class _TeamTab extends ConsumerStatefulWidget {
  const _TeamTab();

  @override
  ConsumerState<_TeamTab> createState() => _TeamTabState();
}

class _TeamTabState extends ConsumerState<_TeamTab> {
  // Tracks which agent IDs have a pending toggle in flight.
  final Set<String> _togglingIds = {};

  Future<void> _toggleAgent(Map<String, dynamic> agent, bool newActive) async {
    final id = agent['id'] as String;
    final name = agent['full_name'] as String? ?? 'this agent';
    final action = newActive ? 'reinstate' : 'suspend';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: newActive
                            ? AppColors.statusCompletedBg
                            : AppColors.statusCancelledBg,
                        borderRadius: BorderRadius.circular(AppRadius.tag),
                      ),
                      child: Icon(
                        newActive ? LucideIcons.userCheck : LucideIcons.userX,
                        size: 16,
                        color: newActive
                            ? AppColors.statusCompleted
                            : AppColors.statusCancelled,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      newActive ? 'Reinstate Agent' : 'Suspend Agent',
                      style: AppTypography.subheading,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  newActive
                      ? 'Reinstate $name? They will be able to sign in again.'
                      : 'Suspend $name? They will be blocked from signing in until reinstated.',
                  style: AppTypography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    DSButton(
                      label: 'Cancel',
                      variant: ButtonVariant.ghost,
                      onPressed: () => Navigator.of(ctx).pop(false),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    DSButton(
                      label: action[0].toUpperCase() + action.substring(1),
                      variant: newActive
                          ? ButtonVariant.primary
                          : ButtonVariant.danger,
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _togglingIds.add(id));
    try {
      await setAgentActive(id, active: newActive);
      ref.invalidate(hqAgentsProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _togglingIds.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final agentsAsync = ref.watch(hqAgentsProvider);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Operations Staff', style: AppTypography.subheading),
                  const SizedBox(height: AppSpacing.xxs),
                  agentsAsync.whenOrNull(
                        data: (agents) => Text(
                          '${agents.length} agent${agents.length == 1 ? '' : 's'} registered',
                          style: AppTypography.caption,
                        ),
                      ) ??
                      const SizedBox.shrink(),
                ],
              ),
              DSButton(
                label: 'Refresh',
                variant: ButtonVariant.ghost,
                size: ButtonSize.sm,
                icon: const Icon(LucideIcons.refreshCw, size: 13),
                onPressed: () => ref.invalidate(hqAgentsProvider),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xl),

          agentsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xxl),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => DSAlertBanner(
              message: 'Could not load agents: $e',
              variant: AlertVariant.error,
              onDismiss: () => ref.invalidate(hqAgentsProvider),
            ),
            data: (agents) {
              if (agents.isEmpty) {
                return DSCard(
                  variant: CardVariant.bordered,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                        ),
                        child: const Icon(
                          LucideIcons.users,
                          size: 28,
                          color: AppColors.inkSubtle,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text('No agents yet', style: AppTypography.subheading),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Share your access token with operations staff '
                        'so they can create their agent accounts.',
                        style: AppTypography.bodyMuted,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: agents.map((agent) {
                  final id = agent['id'] as String;
                  final name = agent['full_name'] as String? ?? '—';
                  final email = agent['email'] as String? ?? '—';
                  final phone = agent['phone'] as String?;
                  final isActive = agent['is_active'] as bool? ?? true;
                  final createdAt = agent['created_at'] as String?;
                  final toggling = _togglingIds.contains(id);

                  String? joinedLabel;
                  if (createdAt != null) {
                    final dt = DateTime.parse(createdAt).toLocal();
                    joinedLabel = 'Joined ${dt.day}/${dt.month}/${dt.year}';
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: DSCard(
                      variant: CardVariant.bordered,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Avatar
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.accentSubtle
                                  : AppColors.surfaceElevated,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                name.isNotEmpty ? name[0].toUpperCase() : '?',
                                style: AppTypography.subheading.copyWith(
                                  color: isActive
                                      ? AppColors.accent
                                      : AppColors.inkSubtle,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),

                          // Name / email / phone
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(name, style: AppTypography.body),
                                    const SizedBox(width: AppSpacing.xs),
                                    DSBadge(
                                      label: isActive ? 'Active' : 'Suspended',
                                      variant: isActive
                                          ? BadgeVariant.completed
                                          : BadgeVariant.cancelled,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  email,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.inkMuted,
                                  ),
                                ),
                                if (phone != null && phone.isNotEmpty) ...[
                                  const SizedBox(height: 1),
                                  Text(
                                    phone,
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.inkSubtle,
                                    ),
                                  ),
                                ],
                                if (joinedLabel != null) ...[
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    joinedLabel,
                                    style: AppTypography.codeSmall.copyWith(
                                      color: AppColors.inkSubtle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // Action button
                          if (toggling)
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            DSButton(
                              label: isActive ? 'Suspend' : 'Reinstate',
                              variant: isActive
                                  ? ButtonVariant.danger
                                  : ButtonVariant.secondary,
                              size: ButtonSize.sm,
                              icon: Icon(
                                isActive
                                    ? LucideIcons.userX
                                    : LucideIcons.userCheck,
                                size: 13,
                              ),
                              onPressed: () => _toggleAgent(agent, !isActive),
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Notifications prefs Tab
// ---------------------------------------------------------------------------

class _NotificationsTab extends StatefulWidget {
  const _NotificationsTab();

  @override
  State<_NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<_NotificationsTab> {
  final _prefs = {
    'New Orders': true,
    'Order Status Changes': true,
    'Payment Received': true,
    'System Alerts': false,
    'Weekly Summary': false,
  };
  final _descriptions = {
    'New Orders': 'Get notified when new fuel orders arrive',
    'Order Status Changes': 'Updates when order status changes',
    'Payment Received': 'When payment is confirmed',
    'System Alerts': 'Platform maintenance and updates',
    'Weekly Summary': 'Weekly performance digest',
  };
  final _icons = {
    'New Orders': LucideIcons.plus,
    'Order Status Changes': LucideIcons.refreshCw,
    'Payment Received': LucideIcons.banknote,
    'System Alerts': LucideIcons.bell,
    'Weekly Summary': LucideIcons.barChart2,
  };

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Column(
        children: _prefs.keys.map((key) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: DSCard(
              variant: CardVariant.bordered,
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: Icon(
                      _icons[key],
                      size: 18,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(key, style: AppTypography.body),
                        Text(_descriptions[key]!, style: AppTypography.caption),
                      ],
                    ),
                  ),
                  Switch(
                    value: _prefs[key]!,
                    onChanged: (v) => setState(() => _prefs[key] = v),
                    activeThumbColor: AppColors.onAccent,
                    activeTrackColor: AppColors.accent,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Security Tab
// ---------------------------------------------------------------------------

class _SecurityTab extends StatefulWidget {
  const _SecurityTab();

  @override
  State<_SecurityTab> createState() => _SecurityTabState();
}

class _SecurityTabState extends State<_SecurityTab> {
  final _currentPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();
  bool _saving = false;

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    // Capture before any awaits so we don't reach across an async gap.
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final confirmCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.modal),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.statusCancelledBg,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                    ),
                    child: const Icon(
                      Icons.delete_forever_outlined,
                      size: 20,
                      color: AppColors.statusCancelled,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('Delete Account', style: AppTypography.subheading),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'This will permanently delete your profile and remove your '
                    'access to Avira. Order history is retained for legal and '
                    'audit reasons. This action cannot be undone.',
                    style: AppTypography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Type DELETE to confirm.',
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  DSInput(
                    controller: confirmCtrl,
                    hint: 'DELETE',
                    onChanged: (_) => setLocal(() {}),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      DSButton(
                        label: 'Cancel',
                        variant: ButtonVariant.ghost,
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      DSButton(
                        label: 'Delete',
                        variant: ButtonVariant.danger,
                        onPressed: confirmCtrl.text.trim() == 'DELETE'
                            ? () => Navigator.of(ctx).pop(true)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    confirmCtrl.dispose();
    if (confirmed != true) return;

    try {
      // Server-side scrub: profile PII redacted, is_active set false,
      // email replaced with deleted+{uid}@invalid. Order history preserved
      // because regulators may audit fuel transactions years later.
      await requestAccountDeletion();
      // Tear down the session — without sign-out the now-disabled profile
      // would still hold a valid bearer token until expiry.
      try {
        await Supabase.instance.client.removeAllChannels();
      } catch (_) {}
      await Supabase.instance.client.auth.signOut(scope: SignOutScope.global);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Account deleted. You have been signed out.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      router.go('/login');
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not delete account: $e'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
    }
  }

  @override
  void dispose() {
    _currentPwCtrl.dispose();
    _newPwCtrl.dispose();
    _confirmPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    final messenger = ScaffoldMessenger.of(context);
    final current = _currentPwCtrl.text;
    final next = _newPwCtrl.text;
    final confirm = _confirmPwCtrl.text;

    if (current.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Enter your current password to confirm.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (next.length < 8) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('New password must be at least 8 characters.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (next != confirm) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Passwords do not match.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      // Re-authenticate before mutating credentials. supabase_flutter exposes
      // no reauthenticate primitive on web, so verify the current password by
      // attempting a fresh signInWithPassword against the same email — this
      // also rotates the access token, which is desirable.
      final email = Supabase.instance.client.auth.currentUser?.email;
      if (email == null) {
        throw Exception('No active session.');
      }
      await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: current,
      );

      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: next),
      );
      if (!mounted) return;
      _currentPwCtrl.clear();
      _newPwCtrl.clear();
      _confirmPwCtrl.clear();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Password updated successfully.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on AuthException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not update password: $e'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.statusCancelled,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Change Password', style: AppTypography.subheading),
          const SizedBox(height: AppSpacing.md),
          DSInput(
            label: 'Current Password',
            controller: _currentPwCtrl,
            obscureText: true,
            prefixIcon: const Icon(LucideIcons.lock, size: 16),
          ),
          const SizedBox(height: AppSpacing.md),
          DSInput(
            label: 'New Password',
            controller: _newPwCtrl,
            obscureText: true,
            prefixIcon: const Icon(LucideIcons.lock, size: 16),
          ),
          const SizedBox(height: AppSpacing.md),
          DSInput(
            label: 'Confirm New Password',
            controller: _confirmPwCtrl,
            obscureText: true,
            prefixIcon: const Icon(LucideIcons.lock, size: 16),
          ),
          const SizedBox(height: AppSpacing.xl),
          DSButton(
            label: 'Update Password',
            variant: ButtonVariant.primary,
            isLoading: _saving,
            onPressed: _saving ? null : _changePassword,
          ),
          const SizedBox(height: AppSpacing.xxxl),

          // Danger zone
          DSCard(
            variant: CardVariant.colored,
            accentColor: AppColors.statusCancelled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Danger Zone',
                  style: AppTypography.subheading.copyWith(
                    color: AppColors.statusCancelled,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Delete Account', style: AppTypography.body),
                          Text(
                            'Permanently delete your account and all data',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    DSButton(
                      label: 'Delete Account',
                      variant: ButtonVariant.danger,
                      size: ButtonSize.sm,
                      onPressed: () => _confirmDeleteAccount(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
