import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/booking_models.dart';
import '../../domain/models/config_models.dart';
import '../state/app_controller.dart';
import '../widgets/common_states.dart';

class CustomerSecurityScreen extends StatefulWidget {
  const CustomerSecurityScreen({super.key, required this.app});
  final AppController app;

  @override
  State<CustomerSecurityScreen> createState() => _CustomerSecurityScreenState();
}

class _CustomerSecurityScreenState extends State<CustomerSecurityScreen> {
  List<UserSessionItem> _sessions = const [];
  List<TrustedDeviceItem> _devices = const [];
  List<UserActivityItem> _activity = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final sRes = await widget.app.repository.getSessions();
    final dRes = await widget.app.repository.getTrustedDevices();
    final aRes = await widget.app.repository.getActivity();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (sRes.isSuccess) _sessions = sRes.data ?? const [];
      if (dRes.isSuccess) _devices = dRes.data ?? const [];
      if (aRes.isSuccess) _activity = aRes.data ?? const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final user = widget.app.currentUser;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'الأمان والجلسات' : 'Security & Devices')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (user != null) ...[
                  Text(
                    isAr ? 'توثيق الحساب' : 'Account Verification',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            user.emailVerified ? Icons.verified_rounded : Icons.mail_outline_rounded,
                            color: user.emailVerified ? AppColors.success : AppColors.warning,
                          ),
                          title: Text(user.email),
                          trailing: user.emailVerified
                              ? StatusBadge(label: isAr ? 'موثق' : 'Verified', color: AppColors.success)
                              : TextButton(
                                  onPressed: () async {
                                    final r = await widget.app.repository.requestVerification('email');
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          r.isSuccess
                                              ? (isAr ? 'تم إرسال طلب التوثيق.' : 'Verification requested.')
                                              : (r.error?.message ?? 'Error'),
                                        ),
                                      ),
                                    );
                                  },
                                  child: Text(isAr ? 'توثيق' : 'Verify'),
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                Text(
                  isAr ? 'الجلسات النشطة' : 'Active Sessions',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 8),
                ..._sessions.map(
                  (s) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        s.isCurrent ? Icons.verified_user_rounded : Icons.devices_rounded,
                        color: s.isCurrent ? AppColors.success : AppColors.brandBlue,
                      ),
                      title: Text(s.deviceName),
                      subtitle: Text('${s.ipAddress} • ${s.lastActiveAt}'),
                      trailing: s.isCurrent
                          ? null
                          : IconButton(
                              tooltip: isAr ? 'إنهاء الجلسة' : 'Revoke session',
                              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                              onPressed: () async {
                                await widget.app.repository.revokeSession(s.id);
                                await _load();
                              },
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    await widget.app.repository.revokeOtherSessions();
                    await _load();
                  },
                  child: Text(isAr ? 'إنهاء جميع الجلسات الأخرى' : 'Sign out other sessions'),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isAr ? 'الأجهزة الموثوقة' : 'Trusted Devices',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        await widget.app.repository.trustCurrentDevice();
                        await _load();
                      },
                      icon: const Icon(Icons.add_moderator_outlined, size: 18),
                      label: Text(isAr ? 'توثيق هذا الجهاز' : 'Trust device'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ..._devices.map(
                  (d) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.phone_iphone_rounded),
                      title: Text(d.deviceName),
                      subtitle: Text(d.lastSeenAt),
                      trailing: d.trusted
                          ? TextButton(
                              onPressed: () async {
                                await widget.app.repository.untrustDevice(d.id);
                                await _load();
                              },
                              child: Text(isAr ? 'إلغاء الثقة' : 'Untrust'),
                            )
                          : StatusBadge(label: isAr ? 'غير موثوق' : 'Untrusted', color: AppColors.warning),
                    ),
                  ),
                ),
                if (_activity.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    isAr ? 'سجل نشاط الحساب' : 'Account Activity',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  ..._activity.take(15).map(
                        (a) => Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          child: ListTile(
                            leading: const Icon(Icons.history_rounded),
                            title: Text(a.description),
                            subtitle: Text(a.createdAt),
                          ),
                        ),
                      ),
                ],
              ],
            ),
    );
  }
}

class SavedPassengersScreen extends StatefulWidget {
  const SavedPassengersScreen({super.key, required this.app});
  final AppController app;

  @override
  State<SavedPassengersScreen> createState() => _SavedPassengersScreenState();
}

class _SavedPassengersScreenState extends State<SavedPassengersScreen> {
  List<SavedPassenger> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await widget.app.repository.getSavedPassengers();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.isSuccess) _items = res.data ?? const [];
    });
  }

  Future<void> _openEditor([SavedPassenger? existing]) async {
    final isAr = widget.app.isArabic;
    final nameCtrl = TextEditingController(text: existing?.fullNameAr ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final passportCtrl = TextEditingController(text: existing?.passportNumber ?? '');
    var gender = existing?.gender ?? 'male';

    final save = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing == null
                    ? (isAr ? 'إضافة مسافر جديد' : 'Add Passenger')
                    : (isAr ? 'تعديل بيانات المسافر' : 'Edit Passenger'),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: isAr ? 'الاسم الكامل' : 'Full Name')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: gender,
                decoration: InputDecoration(labelText: isAr ? 'الجنس' : 'Gender'),
                items: [
                  DropdownMenuItem(value: 'male', child: Text(isAr ? 'ذكر' : 'Male')),
                  DropdownMenuItem(value: 'female', child: Text(isAr ? 'أنثى' : 'Female')),
                ],
                onChanged: (v) {
                  if (v != null) setSheetState(() => gender = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: isAr ? 'رقم الهاتف' : 'Phone')),
              const SizedBox(height: 10),
              TextField(controller: passportCtrl, decoration: InputDecoration(labelText: isAr ? 'رقم الجواز (اختياري)' : 'Passport (optional)')),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(isAr ? 'حفظ' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );

    if (save == true && nameCtrl.text.trim().isNotEmpty) {
      final payload = {
        'full_name_ar': nameCtrl.text.trim(),
        'gender': gender,
        'phone_country_code': existing?.phoneCountryCode ?? '+967',
        'phone': phoneCtrl.text.trim(),
        'passport_number': passportCtrl.text.trim(),
      };
      if (existing == null) {
        await widget.app.repository.createSavedPassenger(payload);
      } else {
        await widget.app.repository.updateSavedPassenger(existing.id, payload);
      }
      await _load();
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
    passportCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'المسافرون المحفوظون' : 'Saved Passengers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(isAr ? 'إضافة' : 'Add'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? EmptyStateView(
                  icon: Icons.groups_outlined,
                  title: isAr ? 'لا يوجد مسافرون محفوظون بعد' : 'No saved passengers yet',
                  actionLabel: isAr ? 'إضافة مسافر' : 'Add Passenger',
                  onAction: () => _openEditor(),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final p = _items[i];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.person_outline_rounded),
                        title: Text(p.fullNameAr, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${p.phoneCountryCode} ${p.phone}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: isAr ? 'تعديل' : 'Edit',
                              icon: const Icon(Icons.edit_outlined, color: AppColors.brandBlue),
                              onPressed: () => _openEditor(p),
                            ),
                            IconButton(
                              tooltip: isAr ? 'حذف' : 'Delete',
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                              onPressed: () async {
                                await widget.app.repository.deleteSavedPassenger(p.id);
                                await _load();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class SupportHelpScreen extends StatefulWidget {
  const SupportHelpScreen({super.key, required this.app});
  final AppController app;

  @override
  State<SupportHelpScreen> createState() => _SupportHelpScreenState();
}

class _SupportHelpScreenState extends State<SupportHelpScreen> {
  List<ContactChannelItem> _channels = const [];
  List<ContactBranchItem> _branches = const [];
  List<CmsPageItem> _pages = const [];
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _msg = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _msg.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final cRes = await widget.app.repository.getContactChannels();
    final bRes = await widget.app.repository.getContactBranches();
    final pRes = await widget.app.repository.getCmsPages();
    if (!mounted) return;
    setState(() {
      if (cRes.isSuccess) _channels = cRes.data ?? const [];
      if (bRes.isSuccess) _branches = bRes.data ?? const [];
      if (pRes.isSuccess) _pages = pRes.data ?? const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'الدعم والأسئلة الشائعة' : 'Support & FAQ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_channels.isNotEmpty) ...[
            Text(
              isAr ? 'قنوات التواصل' : 'Contact Channels',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ..._channels.map(
              (c) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.support_agent_rounded, color: AppColors.brandBlue),
                  title: Text(c.label.isNotEmpty ? c.label : c.type),
                  subtitle: Text(c.value),
                  onTap: () {
                    if (c.value.startsWith('https://')) {
                      launchUrl(Uri.parse(c.value), mode: LaunchMode.externalApplication);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_branches.isNotEmpty) ...[
            Text(
              isAr ? 'الفروع والمكاتب' : 'Branches & Offices',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ..._branches.map(
              (br) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.location_on_outlined, color: AppColors.brandTurquoise),
                  title: Text(br.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text([br.address, br.phone, br.workingHours].where((e) => e.isNotEmpty).join('\n')),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_pages.isNotEmpty) ...[
            Text(
              isAr ? 'المساعدة والسياسات' : 'Help & Policies',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ..._pages.map(
              (p) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  title: Text(p.title),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(p.content.isNotEmpty ? p.content : p.slug),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            isAr ? 'أرسل رسالة للدعم' : 'Send a Message',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(controller: _name, decoration: InputDecoration(labelText: isAr ? 'الاسم' : 'Name')),
                  const SizedBox(height: 10),
                  TextField(controller: _contact, decoration: InputDecoration(labelText: isAr ? 'البريد أو الهاتف' : 'Email or Phone')),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _msg,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: isAr ? 'رسالتك' : 'Message'),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final res = await widget.app.repository.sendContactMessage(
                        name: _name.text,
                        contact: _contact.text,
                        message: _msg.text,
                      );
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            res.isSuccess
                                ? (isAr ? 'تم إرسال رسالتك بنجاح' : 'Message sent')
                                : (res.error?.message ?? 'Error'),
                          ),
                        ),
                      );
                    },
                    child: Text(isAr ? 'إرسال' : 'Send'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await widget.app.errorQueue.enqueue(
                        message: _msg.text.trim().isNotEmpty
                            ? _msg.text.trim()
                            : 'User-submitted diagnostic ping',
                        category: 'user_feedback',
                        screen: 'support',
                      );
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isAr
                                ? 'تم حفظ بلاغك وإرساله تلقائيًا عند توفر الاتصال.'
                                : 'Report queued for automatic delivery.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.bug_report_outlined),
                    label: Text(isAr ? 'إبلاغ عن مشكلة تقنية' : 'Report Technical Issue'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
